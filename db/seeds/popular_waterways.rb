# frozen_string_literal: true

# Seeds the 13 curated stations featured in PopularWaterways ("Well-known waterways")
# on the homepage. Idempotent: skips any station already present in the database so
# live synced data is never overwritten.
#
#   bin/rails runner db/seeds/popular_waterways.rb
#
module PopularWaterwaysSeed
  STATIONS = [
    # Colorado River
    {
      site_number: "09380000",
      name: "COLORADO RIVER AT LEES FERRY, AZ",
      state_code: "az",
      state_name: "Arizona",
      latitude: 36.8647,
      longitude: -111.5879,
      time_zone: "MST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 8.42,
      discharge: 11_400.0
    },
    {
      site_number: "09421500",
      name: "COLORADO RIVER BLW HOOVER DAM, AZ-NV",
      state_code: "nv",
      state_name: "Nevada",
      latitude: 36.0155,
      longitude: -114.7386,
      time_zone: "PST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 12.15,
      discharge: 9_850.0
    },
    {
      site_number: "09427520",
      name: "COLORADO RIVER BELOW PARKER DAM, AZ-CA",
      state_code: "ca",
      state_name: "California",
      latitude: 34.2956,
      longitude: -114.1394,
      time_zone: "PST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 76.30,
      discharge: 6_420.0
    },
    {
      site_number: "usbr3514",
      agency_code: "USBR",
      data_provider: DataProviders::USBR,
      provider_location_id: "USBR-3514",
      name: "Lake Mead at Hoover Dam",
      state_code: "nv",
      state_name: "Nevada",
      latitude: 36.0163,
      longitude: -114.7374,
      time_zone: "MST",
      site_type_code: "LK",
      site_type_name: "Lake, Reservoir, Impoundment",
      gage_height: 1064.25,
      parameter_code: Usbr::ParameterCodes::ELEVATION,
      parameter_name: "Elevation"
    },
    # Mississippi Basin
    {
      site_number: "07010000",
      name: "Mississippi River at St. Louis, MO",
      state_code: "mo",
      state_name: "Missouri",
      latitude: 38.6289,
      longitude: -90.1798,
      time_zone: "CST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 14.80,
      discharge: 162_000.0
    },
    {
      site_number: "07032000",
      name: "MISSISSIPPI RIVER AT MEMPHIS, TN",
      state_code: "tn",
      state_name: "Tennessee",
      latitude: 35.1231,
      longitude: -90.0736,
      time_zone: "CST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 11.40,
      discharge: 418_000.0
    },
    {
      site_number: "07374000",
      name: "Mississippi River at Baton Rouge, LA",
      state_code: "la",
      state_name: "Louisiana",
      latitude: 30.4457,
      longitude: -91.1915,
      time_zone: "CST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 19.65,
      discharge: 512_000.0
    },
    # Great Lakes
    {
      site_number: "04165710",
      name: "DETROIT RIVER AT FORT WAYNE AT DETROIT, MI",
      state_code: "mi",
      state_name: "Michigan",
      latitude: 42.2981,
      longitude: -83.0927,
      time_zone: "EST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 574.12,
      discharge: 214_000.0
    },
    {
      site_number: "04216000",
      name: "NIAGARA RIVER AT BUFFALO NY",
      state_code: "ny",
      state_name: "New York",
      latitude: 42.8778,
      longitude: -78.9056,
      time_zone: "EST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 571.85,
      discharge: 208_000.0
    },
    {
      site_number: "04159130",
      name: "ST. CLAIR RIVER AT PORT HURON, MI",
      state_code: "mi",
      state_name: "Michigan",
      latitude: 42.9892,
      longitude: -82.4233,
      time_zone: "EST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 578.40,
      discharge: 206_000.0
    },
    # Pacific Northwest
    {
      site_number: "14105700",
      name: "COLUMBIA RIVER AT THE DALLES, OR",
      state_code: "or",
      state_name: "Oregon",
      latitude: 45.6073,
      longitude: -121.1723,
      time_zone: "PST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 82.10,
      discharge: 148_000.0
    },
    {
      site_number: "14211720",
      name: "WILLAMETTE RIVER AT PORTLAND, OR",
      state_code: "or",
      state_name: "Oregon",
      latitude: 45.5175,
      longitude: -122.6692,
      time_zone: "PST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 5.45,
      discharge: 34_200.0
    },
    {
      site_number: "13334300",
      name: "SNAKE RIVER NEAR ANATONE, WA",
      state_code: "wa",
      state_name: "Washington",
      latitude: 46.0972,
      longitude: -116.9765,
      time_zone: "PST",
      site_type_code: "ST",
      site_type_name: "Stream",
      gage_height: 6.18,
      discharge: 28_900.0
    }
  ].freeze

  module_function

  def run!(stdout: $stdout)
    now = Time.current.change(sec: 0)
    created = 0
    touched_states = []

    STATIONS.each do |attrs|
      next if MonitoringLocation.exists?(site_number: attrs[:site_number])

      provider = attrs.fetch(:data_provider, DataProviders::USGS)
      agency = attrs.fetch(:agency_code, "USGS")
      provider_location_id = attrs.fetch(:provider_location_id, "USGS-#{attrs[:site_number]}")
      derived = MonitoringLocation.derived_names_for(attrs[:name])

      location = MonitoringLocation.create!(
        agency_code: agency,
        data_provider: provider,
        provider_location_id: provider_location_id,
        site_number: attrs[:site_number],
        name: attrs[:name],
        display_name: derived[:display_name],
        search_name: derived[:search_name],
        slug: MonitoringLocation.slug_for(attrs[:name]),
        site_type_code: attrs[:site_type_code],
        site_type_name: attrs[:site_type_name],
        latitude: attrs[:latitude],
        longitude: attrs[:longitude],
        state_code: attrs[:state_code],
        state_name: attrs[:state_name],
        time_zone: attrs[:time_zone],
        active: true,
        has_water_level: true,
        has_discharge: attrs[:discharge].present?,
        has_temperature: false,
        latest_observed_at: now
      )

      seed_series!(location, attrs, now)
      DisplaySeriesSelection.apply!(location)
      StationSnapshotCache.warm(location)
      touched_states << attrs[:state_code]
      created += 1
    end

    touched_states.uniq.each { |code| StateListingCache.warm(code) }
    SiteStats.warm! if created.positive?

    stdout.puts "Popular waterways seed finished: created=#{created} total=#{PopularWaterways.all_site_numbers.size}"
  end

  def seed_series!(location, attrs, now)
    level_code = attrs.fetch(:parameter_code, "00065")
    level_series = location.time_series.create!(
      provider_series_id: "seed-popular-#{location.site_number}-#{level_code}",
      parameter_code: level_code,
      measurement_kind: "water_level",
      parameter_name: attrs.fetch(:parameter_name, "Gage height"),
      unit_of_measure: "ft",
      selected_for_display: true
    )
    LatestObservation.create!(
      time_series: level_series,
      value: attrs[:gage_height],
      unit_of_measure: "ft",
      observed_at: now,
      synced_at: now
    )

    return if attrs[:discharge].blank?

    flow_code = Usgs::ParameterCodes::DISCHARGE
    flow_series = location.time_series.create!(
      provider_series_id: "seed-popular-#{location.site_number}-#{flow_code}",
      parameter_code: flow_code,
      measurement_kind: "discharge",
      parameter_name: "Streamflow",
      unit_of_measure: "ft3/s",
      selected_for_display: true
    )
    LatestObservation.create!(
      time_series: flow_series,
      value: attrs[:discharge],
      unit_of_measure: "ft3/s",
      observed_at: now,
      synced_at: now
    )
  end
end

PopularWaterwaysSeed.run!
