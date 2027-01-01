#!/usr/bin/env ruby
# SPDX-License-Identifier: AGPL-3.0-only
# frozen_string_literal: true

# The app's identifier and its App Store profile at Apple (owner, 2027-01-01).
#
#   ruby scripts/signing_profile.rb inspect                        # changes nothing
#   ruby scripts/signing_profile.rb protect --confirm UPDATE       # turns on Data Protection and makes a profile that has it
#   ruby scripts/signing_profile.rb fetch --to FILE                # the profile, for signing
#
# It never deletes or changes a profile or a certificate that is there.

require_relative "app_store_listing"

CAPABILITY = "DATA_PROTECTION"
LEVEL = { key: "DATA_PROTECTION_PERMISSION_LEVEL", options: [{ key: "COMPLETE_PROTECTION" }] }.freeze
ENTITLEMENT = "com.apple.developer.default-data-protection"
OLD_PROFILE = "Advocatra Profile"
PROFILE = "Advocatra Profile Protected"
KIND = "IOS_APP_STORE"

def protects?(profile)
  Base64.decode64(profile.dig("attributes", "profileContent")).match?(%r{<key>#{Regexp.escape(ENTITLEMENT)}</key>\s*<string>NSFileProtectionComplete</string>})
end

def bundle(api)
  found = list(api, "/bundleIds", "filter[identifier]" => BUNDLE_ID).find { |item| item.dig("attributes", "identifier") == BUNDLE_ID }
  found || abort("No identifier #{BUNDLE_ID}")
end

# This one takes no limit.
def capabilities(api, id) = api.get("/bundleIds/#{id}/bundleIdCapabilities").fetch("data", [])

def profiles(api, id) = list(api, "/bundleIds/#{id}/profiles")

def show(api, id)
  puts "capabilities: #{capabilities(api, id).map { |item| item.dig('attributes', 'capabilityType') }.join(', ')}"
  profiles(api, id).each do |profile|
    puts "profile #{profile['attributes'].slice('name', 'profileType', 'profileState', 'expirationDate')}, protects: #{protects?(profile)}"
  end
end

# With the certificate of the old profile, because that is the one whose key GitHub has.
def protect(api, id)
  old = profiles(api, id).find { |item| item.dig("attributes", "name") == OLD_PROFILE } || abort("No profile #{OLD_PROFILE}")
  certificates = list(api, "/profiles/#{old['id']}/certificates").map { |item| { type: "certificates", id: item["id"] } }
  abort "#{OLD_PROFILE} has no certificate" if certificates.empty?

  on = capabilities(api, id).find { |item| item.dig("attributes", "capabilityType") == CAPABILITY }
  settings = { capabilityType: CAPABILITY, settings: [LEVEL] }
  if on
    api.patch("/bundleIdCapabilities/#{on['id']}", "bundleIdCapabilities", on["id"], settings)
  else
    api.post("/bundleIdCapabilities", "bundleIdCapabilities", settings, { bundleId: { data: { type: "bundleIds", id: id } } })
  end
  return if profiles(api, id).any? { |item| item.dig("attributes", "name") == PROFILE }

  api.post("/profiles", "profiles", { name: PROFILE, profileType: KIND },
           { bundleId: { data: { type: "bundleIds", id: id } }, certificates: { data: certificates } })
end

def fetch(api, id, path)
  profile = profiles(api, id).find { |item| item.dig("attributes", "name") == PROFILE && item.dig("attributes", "profileState") == "ACTIVE" }
  abort "No active profile #{PROFILE}. Start the app-store workflow with protect." unless profile
  abort "#{PROFILE} does not have #{ENTITLEMENT}" unless protects?(profile)
  File.binwrite(path, Base64.decode64(profile.dig("attributes", "profileContent")))
  puts "#{PROFILE}, until #{profile.dig('attributes', 'expirationDate')}"
end

options = {}
command = ARGV.shift
OptionParser.new do |parser|
  parser.on("--confirm WORD") { |value| options[:confirm] = value }
  parser.on("--to FILE") { |value| options[:to] = value }
end.parse!

case command
when "inspect"
  api = Api.new
  show(api, bundle(api)["id"])
when "protect"
  abort "Type UPDATE in --confirm to change the identifier" unless options[:confirm] == "UPDATE"
  api = Api.new
  id = bundle(api)["id"]
  show(api, id)
  protect(api, id)
  show(api, id)
when "fetch"
  api = Api.new
  fetch(api, bundle(api)["id"], options[:to] || abort("--to is required"))
else abort "Use inspect, protect or fetch"
end
