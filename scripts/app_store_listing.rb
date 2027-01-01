#!/usr/bin/env ruby
# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

# The App Store listing, English (US) only. Modeled on parso-voxglass.
#
#   ruby scripts/app_store_listing.rb check     # lengths and links; no network, runs in CI
#   ruby scripts/app_store_listing.rb inspect   # what App Store Connect has now; changes nothing
#   ruby scripts/app_store_listing.rb apply --screenshots DIR --confirm UPDATE
#   ruby scripts/app_store_listing.rb screenshots --screenshots DIR --confirm UPDATE   # the pictures, no text
#
#   ruby scripts/app_store_listing.rb text --confirm UPDATE                           # the text, no pictures
#   ruby scripts/app_store_listing.rb details --confirm UPDATE                        # category, rating, countries, review notes, build
#
# `apply` writes the text and replaces the screenshots of the version that is
# being prepared. It never submits anything for review.

require "base64"
require "digest"
require "json"
require "net/http"
require "openssl"
require "optparse"
require "uri"

API = "https://api.appstoreconnect.apple.com/v1"
BUNDLE_ID = "guru.parso.advocatra"
LOCALE = "en-US"
DETAILS = File.expand_path("../marketing/app-details.json", __dir__)
METADATA = File.expand_path("../marketing/en-US.json", __dir__)

# In the order in which the store shows them. Ten is the most it takes.
SCREENS = %w[home roadmap client form letter invoice agreement client-roadmap].freeze
DARK_SCREENS = %w[home roadmap].freeze
# On iPad the front page has the roadmap beside it, so a picture of the roadmap alone would be the same one again.
IPAD_INSTEAD = { "roadmap" => "entries" }.freeze
DISPLAYS = { "iphone" => "APP_IPHONE_61", "iphone-large" => "APP_IPHONE_67", "ipad" => "APP_IPAD_PRO_3GEN_129" }.freeze
LIMITS = {
  "name" => 30, "subtitle" => 30, "promotionalText" => 170, "description" => 4000, "keywords" => 100
}.freeze
VERSION_FIELDS = %w[description keywords promotionalText supportUrl marketingUrl].freeze
INFO_FIELDS = %w[name subtitle privacyPolicyUrl].freeze
EDITABLE = %w[PREPARE_FOR_SUBMISSION INVALID_BINARY REJECTED METADATA_REJECTED DEVELOPER_REJECTED].freeze

def files_for(mode)
  instead = mode == "ipad" ? IPAD_INSTEAD : {}
  SCREENS.map { |screen| "#{mode}-#{instead.fetch(screen, screen)}.png" } +
    DARK_SCREENS.map { |screen| "#{mode}-dark-#{instead.fetch(screen, screen)}.png" }
end

def check(metadata)
  problems = LIMITS.filter_map do |field, limit|
    length = metadata.fetch(field).length
    puts format("%-16s %4d of %d", field, length, limit)
    "#{field} is #{length} characters, and the limit is #{limit}" if length > limit
  end
  problems << "keywords must not have spaces after commas" if metadata.fetch("keywords").match?(/,\s/)
  site = File.expand_path("../site", __dir__)
  %w[supportUrl marketingUrl privacyPolicyUrl].each do |field|
    page = metadata.fetch(field).sub("https://johnarleyburns.github.io/advocatra-ios/", "")
    page = "index.html" if page.empty?
    problems << "#{field} points to a page that is not in site/" unless File.file?(File.join(site, page))
  end
  details = JSON.parse(File.read(DETAILS))
  tip = details.fetch("tip")
  asked = File.read(File.expand_path("../AdvocatraCore/Maker.swift", __dir__)).scan(/= "(guru\.parso\.advocatra\.tip\.\w+)"/).flatten
  problems << "the app asks for another tip than the store sells" unless asked == [tip["productId"]]
  problems << "the tip description is over 55 characters" if tip["description"].length > 55
  problems << "too many screenshots" if files_for("iphone").length > 10
  abort problems.join("\n") unless problems.empty?
  puts "Store listing: OK"
end

class Api
  def initialize
    key = OpenSSL::PKey.read(Base64.decode64(ENV.fetch("ASC_KEY_P8_BASE64")))
    head = encode(alg: "ES256", kid: ENV.fetch("ASC_KEY_ID"), typ: "JWT")
    body = encode(iss: ENV.fetch("ASC_ISSUER_ID"), aud: "appstoreconnect-v1", exp: Time.now.to_i + 900)
    numbers = OpenSSL::ASN1.decode(key.sign("SHA256", "#{head}.#{body}")).value.map(&:value)
    raw = numbers.map { |number| [number.to_s(16).rjust(64, "0")].pack("H*") }.join
    @token = "#{head}.#{body}.#{Base64.urlsafe_encode64(raw, padding: false)}"
  end

  def get(path, params = {})
    uri = URI(address(path))
    uri.query = URI.encode_www_form(params) unless params.empty?
    send_request(Net::HTTP::Get.new(uri))
  end

  def post(path, type, attributes, relationships = {})
    write(Net::HTTP::Post, path, { type: type, attributes: attributes, relationships: relationships })
  end

  def patch(path, type, id, attributes, relationships = {})
    write(Net::HTTP::Patch, path, { type: type, id: id, attributes: attributes, relationships: relationships })
  end

  # A whole body, for the few calls that need more than one resource.
  def send_body(verb, url, body)
    request = verb.new(URI(url))
    request.body = JSON.generate(body)
    send_request(request)
  end

  def delete(path) = send_request(Net::HTTP::Delete.new(URI(address(path))))

  private

  # In-app purchases are at /v2, everything else at /v1.
  def address(path) = path.start_with?("/v2/") ? API.delete_suffix("/v1") + path : "#{API}#{path}"

  def encode(value) = Base64.urlsafe_encode64(JSON.generate(value), padding: false)

  def write(verb, path, data)
    data.delete(:relationships) if data[:relationships] && data[:relationships].empty?
    request = verb.new(URI(address(path)))
    request.body = JSON.generate(data: data)
    send_request(request).fetch("data")
  end

  def send_request(request)
    request["Authorization"] = "Bearer #{@token}"
    request["Content-Type"] = "application/json"
    response = Net::HTTP.start(request.uri.host, request.uri.port, use_ssl: true) { |http| http.request(request) }
    return response.body.to_s.empty? ? {} : JSON.parse(response.body) if response.is_a?(Net::HTTPSuccess)

    abort "App Store Connect #{request.method} #{request.uri.path}: #{response.code} #{response.body}"
  end
end

def list(api, path, params = {}) = api.get(path, { "limit" => 50 }.merge(params)).fetch("data", [])

def app_id(api)
  app = api.get("/apps", "filter[bundleId]" => BUNDLE_ID).fetch("data", []).first
  abort "No app #{BUNDLE_ID} in App Store Connect" unless app
  puts "#{app.dig('attributes', 'name')} (#{app['id']})"
  app["id"]
end

def inspect_listing(api)
  id = app_id(api)
  list(api, "/apps/#{id}/appInfos").each do |info|
    list(api, "/appInfos/#{info['id']}/appInfoLocalizations").each do |item|
      puts "  info #{item['attributes'].slice('locale', *INFO_FIELDS)}"
    end
  end
  list(api, "/apps/#{id}/appStoreVersions").each do |version|
    puts "  version #{version['attributes'].slice('versionString', 'appStoreState')}"
    list(api, "/appStoreVersions/#{version['id']}/appStoreVersionLocalizations").each do |item|
      puts "    #{item.dig('attributes', 'locale')}: description #{item.dig('attributes', 'description').to_s.length} characters"
      list(api, "/appStoreVersionLocalizations/#{item['id']}/appScreenshotSets").each do |set|
        count = list(api, "/appScreenshotSets/#{set['id']}/appScreenshots").length
        puts "      #{set.dig('attributes', 'screenshotDisplayType')}: #{count} screenshots"
      end
    end
  end
end

# What App Review needs besides the text. Says whether it is there, and prints nothing personal.
def missing(api)
  id = app_id(api)
  look = lambda do |path|
    api.get(path)["data"]
  rescue SystemExit
    nil
  end
  filled = ->(data, *names) { names.map { |name| "#{name}: #{data&.dig('attributes', name).to_s.empty? ? 'MISSING' : 'set'}" }.join(", ") }

  app = look.call("/apps/#{id}")
  puts "content rights: #{app&.dig('attributes', 'contentRightsDeclaration') || 'MISSING'}"
  prices = look.call("/appPriceSchedules/#{id}/manualPrices")
  puts "price: #{prices.nil? || prices.empty? ? 'MISSING' : 'set'}"
  list(api, "/apps/#{id}/inAppPurchasesV2").each { |item| puts "sells #{item['attributes'].slice('name', 'productId', 'state')}" }
  places = look.call("/apps/#{id}/appAvailabilityV2")
  puts "availability: #{places ? 'set' : 'MISSING'}"
  list(api, "/apps/#{id}/appInfos").each do |info|
    category = look.call("/appInfos/#{info['id']}/primaryCategory")
    puts "category: #{category ? category['id'] : 'MISSING'}"
    rating = look.call("/appInfos/#{info['id']}/ageRatingDeclaration")
    open = (rating || {}).fetch("attributes", {}).select { |_, value| value.nil? }.keys
    puts "age rating: #{rating ? "#{open.length} of #{rating['attributes'].length} answers open" : 'MISSING'} (#{info.dig('attributes', 'appStoreAgeRating') || 'no rating'})"
    puts "  open: #{open.join(', ')}" unless open.empty?
    puts "  answered: #{(rating || {}).fetch('attributes', {}).compact}"
  end
  list(api, "/apps/#{id}/appStoreVersions").each do |version|
    puts "version #{version.dig('attributes', 'versionString')}: #{version.dig('attributes', 'appStoreState')}, " +
         filled.call(version, "copyright", "releaseType")
    build = look.call("/appStoreVersions/#{version['id']}/build")
    puts "  build chosen: #{build ? build.dig('attributes', 'version') : 'NONE'}"
    review = look.call("/appStoreVersions/#{version['id']}/appStoreReviewDetail")
    puts "  review: #{review ? filled.call(review, 'contactFirstName', 'contactLastName', 'contactPhone', 'contactEmail', 'notes') : 'MISSING'}"
  end
  api.get("/builds", "filter[app]" => id, "sort" => "-uploadedDate", "limit" => 3)["data"].each do |build|
    puts "upload #{build['attributes'].slice('version', 'processingState', 'usesNonExemptEncryption', 'minOsVersion', 'expired')}"
  end
  puts "Not visible from here: App Privacy answers, EU trader status, agreements"
end

# The answers of the owner in marketing/app-details.json, and the newest build. Each part says how it went, so that one
# refusal does not hide the others. The phone number is his to enter.
def details(api, wanted)
  id = app_id(api)
  failed = []
  step = lambda do |name, &work|
    puts "#{name}: #{work.call}"
  rescue SystemExit => e
    failed << name
    puts "#{name}: REFUSED #{e.message[0, 600]}"
  end
  info = list(api, "/apps/#{id}/appInfos").find { |item| EDITABLE.include?(item.dig("attributes", "appStoreState") || item.dig("attributes", "state")) }
  version = editable_version(api, id)

  step.call("content rights") do
    api.patch("/apps/#{id}", "apps", id, { contentRightsDeclaration: wanted["contentRights"] }).dig("attributes", "contentRightsDeclaration")
  end
  step.call("categories") do
    links = wanted["categories"].to_h { |name, category| [name, { data: { type: "appCategories", id: category } }] }
    api.patch("/appInfos/#{info['id']}", "appInfos", info["id"], {}, links)
    wanted["categories"].values.join(", ")
  end
  step.call("age rating") do
    rating = api.get("/appInfos/#{info['id']}/ageRatingDeclaration")["data"]
    answers = wanted["ageRating"]["none"].to_h { |name| [name, "NONE"] }.merge(wanted["ageRating"]["no"].to_h { |name| [name, false] })
    api.patch("/ageRatingDeclarations/#{rating['id']}", "ageRatingDeclarations", rating["id"], answers)
    api.get("/appInfos/#{info['id']}")["data"]["attributes"].slice("appStoreAgeRating")
  end
  step.call("copyright") do
    api.patch("/appStoreVersions/#{version['id']}", "appStoreVersions", version["id"], { copyright: wanted["copyright"] }).dig("attributes", "copyright")
  end
  step.call("review") do
    found = begin
      api.get("/appStoreVersions/#{version['id']}/appStoreReviewDetail")["data"]
    rescue SystemExit
      nil
    end
    # Apple takes no new contact without a phone number. It is no part of this public repository, and is never printed.
    phone = review_phone
    answers = phone ? wanted["review"].merge("contactPhone" => phone) : wanted["review"]
    if found
      api.patch("/appStoreReviewDetails/#{found['id']}", "appStoreReviewDetails", found["id"], answers)
    else
      next "needs a phone number the first time" unless phone

      api.post("/appStoreReviewDetails", "appStoreReviewDetails", answers,
               { appStoreVersion: { data: { type: "appStoreVersions", id: version["id"] } } })
    end
    "contact and notes set"
  end
  step.call("countries") { countries(api, id, wanted["territories"]) }
  step.call("price") { free(api, id, wanted["price"]) }
  step.call("tip") { sell(api, id, wanted["tip"], wanted["territories"]) }
  step.call("build") do
    newest = api.get("/builds", "filter[app]" => id, "filter[processingState]" => "VALID", "sort" => "-uploadedDate", "limit" => 1)["data"].first
    api.send_body(Net::HTTP::Patch, "#{API}/appStoreVersions/#{version['id']}/relationships/build", { data: { type: "builds", id: newest["id"] } })
    newest.dig("attributes", "version")
  end
  missing(api)
  abort "Refused: #{failed.join(', ')}" unless failed.empty?
end

def attempt
  yield
rescue SystemExit
  nil
end

def point_for(points, price)
  found = points.find { |point| point.dig("attributes", "customerPrice").to_f == price.to_f }
  found ? found["id"] : abort("Apple has no price of #{price}")
end

# The price of the app itself.
def free(api, id, price)
  points = api.get("/apps/#{id}/appPricePoints", "filter[territory]" => "USA", "limit" => 200)["data"]
  schedule(api, "app", "apps", id, "appPrice", point_for(points, price))
  "$#{price}"
end

def schedule(api, name, type, id, price_type, point)
  inline = "${price}"
  parent = name == "app" ? {} : { inAppPurchaseV2: { data: { type: type, id: id } } }
  api.send_body(Net::HTTP::Post, "#{API}/#{price_type}Schedules", {
    data: { type: "#{price_type}Schedules", relationships: {
      name => { data: { type: type, id: id } },
      baseTerritory: { data: { type: "territories", id: "USA" } },
      manualPrices: { data: [{ type: "#{price_type}s", id: inline }] }
    } },
    included: [{ type: "#{price_type}s", id: inline, attributes: { startDate: nil },
                 relationships: parent.merge("#{price_type}Point" => { data: { type: "#{price_type}Points", id: point } }) }]
  })
end

# The tip: the product, its name, its countries and its price.
def sell(api, id, tip, territories)
  item = list(api, "/apps/#{id}/inAppPurchasesV2").find { |found| found.dig("attributes", "productId") == tip["productId"] }
  item ||= api.post("/v2/inAppPurchases", "inAppPurchases",
                    { name: tip["name"], productId: tip["productId"], inAppPurchaseType: "CONSUMABLE",
                      reviewNote: "Settings, About, Tip Jar. An optional tip that unlocks nothing." },
                    { app: { data: { type: "apps", id: id } } })
  api.patch("/v2/inAppPurchases/#{item['id']}", "inAppPurchases", item["id"], { name: tip["name"] }) unless item.dig("attributes", "name") == tip["name"]
  product = { data: { type: "inAppPurchases", id: item["id"] } }
  version = list(api, "/v2/inAppPurchases/#{item['id']}/versions").first ||
            api.post("/inAppPurchaseVersions", "inAppPurchaseVersions", {}, { inAppPurchase: product })
  words = { name: tip["name"], description: tip["description"] }
  if (text = list(api, "/inAppPurchaseVersions/#{version['id']}/localizations").first)
    api.patch("/v2/inAppPurchaseLocalizations/#{text['id']}", "inAppPurchaseLocalizations", text["id"], words)
  else
    api.post("/v2/inAppPurchaseLocalizations", "inAppPurchaseLocalizations", { locale: LOCALE }.merge(words),
             { version: { data: { type: "inAppPurchaseVersions", id: version["id"] } } })
  end
  unless attempt { api.get("/v2/inAppPurchases/#{item['id']}/inAppPurchaseAvailability")["data"] }
    api.post("/inAppPurchaseAvailabilities", "inAppPurchaseAvailabilities", { availableInNewTerritories: false },
             { inAppPurchase: product, availableTerritories: { data: territories.map { |code| { type: "territories", id: code } } } })
  end
  points = api.get("/v2/inAppPurchases/#{item['id']}/pricePoints", "filter[territory]" => "USA", "limit" => 8000)["data"]
  schedule(api, "inAppPurchase", "inAppPurchases", item["id"], "inAppPurchasePrice", point_for(points, tip["price"]))
  "$#{tip['price']}, #{api.get("/v2/inAppPurchases/#{item['id']}")['data'].dig('attributes', 'state')}"
end

# App Review wants to see where the tip is sold.
def show_tip(api, id, path)
  bytes = File.binread(path)
  sold = JSON.parse(File.read(DETAILS)).fetch("tip")["productId"]
  list(api, "/apps/#{id}/inAppPurchasesV2").each do |item|
    next unless item.dig("attributes", "productId") == sold
    next if attempt { api.get("/v2/inAppPurchases/#{item['id']}/appStoreReviewScreenshot")["data"] }

    shot = api.post("/inAppPurchaseAppStoreReviewScreenshots", "inAppPurchaseAppStoreReviewScreenshots",
                    { fileName: File.basename(path), fileSize: bytes.bytesize },
                    { inAppPurchaseV2: { data: { type: "inAppPurchases", id: item["id"] } } })
    send_parts(shot, bytes, path)
    api.patch("/inAppPurchaseAppStoreReviewScreenshots/#{shot['id']}", "inAppPurchaseAppStoreReviewScreenshots", shot["id"],
              { uploaded: true, sourceFileChecksum: Digest::MD5.hexdigest(bytes) })
    puts "#{item.dig('attributes', 'productId')}: picture for App Review"
  end
end

# Straight from the event, because GitHub writes the environment of a step into the public log.
def review_phone
  event = ENV.fetch("GITHUB_EVENT_PATH", nil)
  phone = event && JSON.parse(File.read(event)).dig("inputs", "phone")
  phone unless phone.to_s.strip.empty?
end

def countries(api, id, wanted)
  existing = begin
    api.get("/apps/#{id}/appAvailabilityV2")["data"]
  rescue SystemExit
    nil
  end
  return "set already, change it by hand" if existing

  all = api.get("/territories", "limit" => 200)["data"].map { |item| item["id"] }
  abort "Unknown: #{(wanted - all).join(', ')}" unless (wanted - all).empty?
  name = ->(code) { "${#{code.downcase}}" }
  api.send_body(Net::HTTP::Post, API.sub("/v1", "/v2") + "/appAvailabilities", {
    data: { type: "appAvailabilities", attributes: { availableInNewTerritories: false }, relationships: {
      app: { data: { type: "apps", id: id } },
      territoryAvailabilities: { data: all.map { |code| { type: "territoryAvailabilities", id: name.call(code) } } }
    } },
    included: all.map do |code|
      { type: "territoryAvailabilities", id: name.call(code), attributes: { available: wanted.include?(code) },
        relationships: { territory: { data: { type: "territories", id: code } } } }
    end
  })
  "#{wanted.join(', ')} only"
end

def localization(api, parent_path, child, type, parent_type, parent_id, attributes)
  path = "#{parent_path}/#{child}"
  found = list(api, path).find { |item| item.dig("attributes", "locale") == LOCALE }
  return api.patch("/#{type}/#{found['id']}", type, found["id"], attributes) if found

  relation = parent_type.sub(/s\z/, "")
  api.post("/#{type}", type, attributes.merge("locale" => LOCALE),
           relation => { data: { type: parent_type, id: parent_id } })
end

def send_parts(shot, bytes, path)
  shot.dig("attributes", "uploadOperations").each do |part|
    uri = URI(part.fetch("url"))
    request = Net::HTTPGenericRequest.new(part.fetch("method"), true, true, uri.request_uri)
    part.fetch("requestHeaders").each { |header| request[header["name"]] = header["value"] }
    request.body = bytes.byteslice(part.fetch("offset"), part.fetch("length"))
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(request) }
    abort "Upload of #{File.basename(path)} failed: #{response.code}" unless response.is_a?(Net::HTTPSuccess)
  end
end

def upload(api, set_id, path)
  bytes = File.binread(path)
  shot = api.post("/appScreenshots", "appScreenshots", { fileName: File.basename(path), fileSize: bytes.bytesize },
                  { appScreenshotSet: { data: { type: "appScreenshotSets", id: set_id } } })
  send_parts(shot, bytes, path)
  api.patch("/appScreenshots/#{shot['id']}", "appScreenshots", shot["id"],
            { uploaded: true, sourceFileChecksum: Digest::MD5.hexdigest(bytes) })
  puts "  #{File.basename(path)}"
end

def editable_version(api, id)
  version = list(api, "/apps/#{id}/appStoreVersions").find do |item|
    EDITABLE.include?(item.dig("attributes", "appStoreState"))
  end
  version || abort("App Store Connect has no version that can be edited")
end

# Writes the text, then reads it back.
def update_text(api, metadata)
  id = app_id(api)
  version = editable_version(api, id)
  apply_text(api, metadata, id, version)
  now = current_text(api, version).fetch("attributes")
  different = VERSION_FIELDS.reject { |field| now[field].to_s.strip == metadata.fetch(field).strip }
  abort "Not as written: #{different.join(', ')}" unless different.empty?
  puts "App Store Connect has the same text"
end

# Without metadata only the screenshots change.
def apply(api, metadata, folder)
  missing = DISPLAYS.keys.flat_map { |mode| files_for(mode) }.reject { |name| File.file?(File.join(folder, name)) }
  abort "Missing screenshots: #{missing.join(', ')}" unless missing.empty?
  # Byte 25 of a PNG is the color type, and 2 is plain RGB.
  clear = DISPLAYS.keys.flat_map { |mode| files_for(mode) }.reject { |name| File.binread(File.join(folder, name), 26).getbyte(25) == 2 }
  abort "Screenshots with an alpha channel: #{clear.join(', ')}" unless clear.empty?

  id = app_id(api)
  version = editable_version(api, id)
  text = metadata ? apply_text(api, metadata, id, version) : current_text(api, version)
  apply_screenshots(api, text, folder)
  tip = File.join(folder, "iphone-tips.png")
  show_tip(api, id, tip) if File.file?(tip)
end

def current_text(api, version)
  found = list(api, "/appStoreVersions/#{version['id']}/appStoreVersionLocalizations").find do |item|
    item.dig("attributes", "locale") == LOCALE
  end
  found || abort("App Store Connect has no #{LOCALE} text to put screenshots under")
end

def apply_text(api, metadata, id, version)
  info = list(api, "/apps/#{id}/appInfos").find do |item|
    EDITABLE.include?(item.dig("attributes", "appStoreState") || item.dig("attributes", "state"))
  end
  abort "App Store Connect has no app information that can be edited" unless info

  localization(api, "/appInfos/#{info['id']}", "appInfoLocalizations", "appInfoLocalizations", "appInfos",
               info["id"], metadata.slice(*INFO_FIELDS))
  text = localization(api, "/appStoreVersions/#{version['id']}", "appStoreVersionLocalizations",
                      "appStoreVersionLocalizations", "appStoreVersions", version["id"],
                      metadata.slice(*VERSION_FIELDS))
  puts "Text updated"
  text
end

def apply_screenshots(api, text, folder)
  sets = list(api, "/appStoreVersionLocalizations/#{text['id']}/appScreenshotSets")
  DISPLAYS.each do |mode, display|
    set = sets.find { |item| item.dig("attributes", "screenshotDisplayType") == display }
    set ||= api.post("/appScreenshotSets", "appScreenshotSets", { screenshotDisplayType: display },
                     { appStoreVersionLocalization: { data: { type: "appStoreVersionLocalizations", id: text["id"] } } })
    list(api, "/appScreenshotSets/#{set['id']}/appScreenshots").each do |old|
      api.delete("/appScreenshots/#{old['id']}")
    end
    puts display
    files_for(mode).each { |name| upload(api, set["id"], File.join(folder, name)) }
  end
end

# signing_profile.rb uses the code above.
return unless $PROGRAM_NAME == __FILE__

options = {}
command = ARGV.shift
OptionParser.new do |parser|
  parser.on("--screenshots DIR") { |value| options[:screenshots] = value }
  parser.on("--confirm WORD") { |value| options[:confirm] = value }
end.parse!
metadata = JSON.parse(File.read(METADATA))

case command
when "check" then check(metadata)
when "inspect"
  api = Api.new
  inspect_listing(api)
  missing(api)
when "text"
  abort "Type UPDATE in --confirm to change the listing" unless options[:confirm] == "UPDATE"
  check(metadata)
  update_text(Api.new, metadata)
when "details"
  abort "Type UPDATE in --confirm to change the listing" unless options[:confirm] == "UPDATE"
  details(Api.new, JSON.parse(File.read(DETAILS)))
when "apply", "screenshots"
  abort "Type UPDATE in --confirm to change the listing" unless options[:confirm] == "UPDATE"
  abort "--screenshots is required" unless options[:screenshots]
  check(metadata)
  apply(Api.new, command == "apply" ? metadata : nil, options[:screenshots])
else abort "Use check, inspect, text, details, apply or screenshots"
end
