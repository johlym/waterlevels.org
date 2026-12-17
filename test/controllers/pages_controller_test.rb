require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  %w[about accessibility aup disclosures faq privacy terms].each do |page|
    test "renders #{page}" do
      get "/#{page}"
      assert_response :success
      assert_includes response.headers["Cache-Control"], "public"
    end
  end

  test "accessibility page states the target and the map workaround" do
    get accessibility_path
    assert_response :success
    assert_includes response.body, "Accessibility"
    assert_includes response.body, "WCAG 2.2 Level AA"
    assert_includes response.body, "not a claim that every page conforms"
    assert_includes response.body, "Stations in view"
    assert_includes response.body, "contact@waterpulse.org"
    assert_includes response.body, contact_path
  end

  test "aup page publishes the current acceptable use policy" do
    get aup_path
    assert_response :success
    assert_includes response.body, "Acceptable Use Policy"
    assert_includes response.body, "Last reviewed August 30, 2026"
    assert_includes response.body, "Prohibited Activity"
    assert_includes response.body, "confirmed opt-in"
    assert_includes response.body, aup_path
  end

  test "privacy page publishes the current privacy policy" do
    get privacy_path
    assert_response :success
    assert_includes response.body, "Privacy Policy"
    assert_includes response.body, "August 30, 2026"
    assert_includes response.body, "Cloudflare"
    assert_includes response.body, "Fathom Analytics"
    assert_includes response.body, "Sentry"
    assert_includes response.body, "Bento"
    assert_includes response.body, "General Data Protection Regulation"
    assert_includes response.body, "Johnathan Lyman"
    assert_includes response.body, "https://johnathan.org"
    assert_includes response.body, "WaterPulse.org was formerly WaterLevels.org."
    assert_includes response.body, "October 1, 2026"
    assert_includes response.body, contact_path
    refute_includes response.body, "Bytoro"
    refute_includes response.body, "our company"
  end

  test "about page credits the project to Johnathan Lyman" do
    get about_path
    assert_response :success
    assert_includes response.body, "personal project"
    assert_includes response.body, "Johnathan Lyman"
    assert_includes response.body, "https://johnathan.org"
    assert_includes response.body, "WaterPulse.org was formerly WaterLevels.org."
    refute_includes response.body, "Bytoro"
  end

  test "terms page publishes the current terms and conditions" do
    get terms_path
    assert_response :success
    assert_includes response.body, "Terms and Conditions"
    assert_includes response.body, "Johnathan Lyman"
    assert_includes response.body, "https://johnathan.org"
    assert_includes response.body, "personal project"
    assert_includes response.body, "WaterPulse.org was formerly WaterLevels.org."
    assert_includes response.body, "October 1, 2026"
    refute_includes response.body, "Bytoro"
    assert_includes response.body, "$100"
    refute_includes response.body, "mpkwali0-x9idrhsjr8a"
    assert_includes response.body, privacy_path
    assert_includes response.body, aup_path
    assert_includes response.body, accessibility_path
    assert_includes response.body, contact_path
  end

  test "disclosures page attributes USGS and NWS flood data" do
    get disclosures_path
    assert_response :success
    assert_includes response.body, "agency water data"
    assert_includes response.body, "Bureau of Reclamation"
    assert_includes response.body, "Army Corps of Engineers"
    assert_includes response.body, "Alpowa Creek"
    assert_includes response.body, "Lake Oroville"
    assert_includes response.body, "https://cdec.water.ca.gov/"
    assert_includes response.body, "National Water Prediction Service"
    assert_includes response.body, "https://water.noaa.gov/"
    assert_includes response.body, "https://api.water.noaa.gov/nwps/v1/docs/"
    assert_includes response.body, "https://data.usbr.gov/"
    assert_includes response.body, "https://cwms-data.usace.army.mil/cwms-data/"
    assert_includes response.body, "Flood categories"
    assert_includes response.body, "https://api.water.usgs.gov/nldi/"
    assert_includes response.body, "more severe of the NWPS observed category and the NWPS forecast category"
    assert_includes response.body, "California Department of Water Resources"
    assert_includes response.body, "https://www.zippopotam.us/"
    assert_includes response.body, "Information from your visit"
    assert_includes response.body, privacy_path
    assert_includes response.body, "estimated daily mean"
    assert_includes response.body, "about 35 days"
    assert_includes response.body, "about ten years"
  end

  test "faq page covers NWS flood data sources and alerts" do
    get faq_path
    assert_response :success
    assert_includes response.body, "What flood data do you show?"
    assert_includes response.body, "Why doesn’t every station have flood stages?"
    assert_includes response.body, "What is the flood alerts list?"
    assert_includes response.body, "Is this an official USGS, USBR, USACE, or NWS website?"
    assert_includes response.body, "personal project by"
    assert_includes response.body, "Johnathan Lyman"
    assert_includes response.body, "https://johnathan.org"
    refute_includes response.body, "Bytoro"
    assert_includes response.body, "National Water Prediction Service"
    assert_includes response.body, "https://water.noaa.gov/"
    assert_includes response.body, "https://api.water.noaa.gov/nwps/v1/docs/"
    assert_includes response.body, 'id="flood-data"'
    assert_includes response.body, alerts_path
  end

  test "faq page has an Email Alerts category covering signup through unsubscribe" do
    get faq_path
    assert_response :success
    assert_includes response.body, "Email Alerts"
    assert_includes response.body, 'data-faq-category-param="email"'
    assert_includes response.body, 'id="email-alerts"'
    assert_includes response.body, "How do email alerts work?"
    assert_includes response.body, "How do I subscribe to a station?"
    assert_includes response.body, "What kinds of emails can I get?"
    assert_includes response.body, "What is the daily digest?"
    assert_includes response.body, "How do threshold alerts work?"
    assert_includes response.body, "How do I manage preferences or watch more stations?"
    assert_includes response.body, "How do I change my time zone or digest time?"
    assert_includes response.body, "How do I pause or unsubscribe?"
    assert_includes response.body, "I didn’t get an email / I lost my manage link"
    assert_includes response.body, "Are these official flood warnings?"
    assert_includes response.body, "How do you use my email address?"
    assert_includes response.body, subscriptions_path
    assert_includes response.body, privacy_path
    assert_includes response.body, 'id="email-timezone"'
    assert_includes response.body, 'id="email-unsubscribe"'
  end

  test "returns markdown for disclosures when agents request it" do
    get disclosures_path, headers: {
      "Accept" => "text/markdown",
      "User-Agent" => "curl/8.5.0"
    }

    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "USGS"
    assert_includes response.body, "National Water Prediction Service"
    assert response.headers["x-markdown-tokens"].to_i.positive?
    assert_includes response.headers["Vary"], "Accept"
  end

  test "404s unknown pages" do
    get "/pages/nope"
    assert_response :not_found
  end
end
