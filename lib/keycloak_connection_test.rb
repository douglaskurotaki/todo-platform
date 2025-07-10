require "net/http"
require "uri"
require "omniauth_openid_connect"

class KeycloakConnectionTest
  ISSUER        = ENV.fetch("KEYCLOAK_ISSUER", "http://keycloak:8080/realms/todo-platform")
  ISSUER_URI    = URI(ISSUER)
  CLIENT_ID     = ENV.fetch("KEYCLOAK_CLIENT_ID",     "rails-app")
  CLIENT_SECRET = ENV.fetch("KEYCLOAK_CLIENT_SECRET", "secret")
  REDIRECT_URI  = ENV.fetch("KEYCLOAK_REDIRECT_URI",  "http://localhost:3000/users/auth/keycloak/callback")

  def initialize
    @issuer = ENV["KEYCLOAK_ISSUER"] || "http://keycloak:8080/realms/todo-platform"
    @client_id = ENV["KEYCLOAK_CLIENT_ID"] || "rails-app"
    @client_secret = ENV["KEYCLOAK_CLIENT_SECRET"] || "secret"
  end

  def test_issuer_url
    puts "🔍 Testing Issuer URL..."
    uri = URI(@issuer)
    response = Net::HTTP.get_response(uri)
    log_response("Issuer", response)
  end

  def test_openid_connect_discovery
    puts "\n🔍 Testing OpenID Connect Discovery..."
    discovery_url = "#{@issuer}/.well-known/openid-configuration"
    uri = URI(discovery_url)
    response = Net::HTTP.get_response(uri)
    log_response("Discovery", response)
  end

  def test_client_credentials
    puts "\n🔐 Testing Client Credentials..."
    token_url = "#{@issuer}/protocol/openid-connect/token"
    uri = URI(token_url)
    response = Net::HTTP.post_form(uri, {
      grant_type: "client_credentials",
      client_id: @client_id,
      client_secret: @client_secret
    })
    log_response("Token Request", response)
  end

  def test_openid_connect_with_gem
    puts "\n🔍 Testing OpenID Connect with omniauth_openid_connect gem..."

    strategy = OmniAuth::Strategies::OpenIDConnect.new(nil, {
      name: :keycloak,
      scope: [ :openid, :email, :profile ],
      response_type: :code,
      issuer: @issuer,
      discovery: true,
      client_options: {
        port: ENV["KEYCLOAK_PORT"] || 8080,
        scheme: ENV["KEYCLOAK_SCHEME"] || "http",
        host: ENV["KEYCLOAK_HOST"] || "keycloak",
        identifier: @client_id,
        secret: @client_secret,
        redirect_uri: ENV["KEYCLOAK_REDIRECT_URI"] || "http://localhost:3000/users/auth/keycloak/callback"
      }
    })

    # Test Discovery Document
    begin
      discovery_url = "#{@issuer}/.well-known/openid-configuration"
      uri = URI(discovery_url)
      response = Net::HTTP.get_response(uri)
      if response.code == "200"
        puts "✅ Discovery Document Loaded Successfully!"
        puts response.body
      else
        puts "❌ Failed to load Discovery Document. Status: #{response.code}"
      end
    rescue StandardError => e
      puts "❌ Failed to load Discovery Document: #{e.message}"
    end

    # Test Client Credentials
    begin
      token_response = strategy.client.access_token!(
        grant_type: "client_credentials",
        client_id: @client_id,
        client_secret: @client_secret
      )
      puts "✅ Token Received Successfully!"
      puts "🔑 Token: #{token_response.token}"
    rescue StandardError => e
      puts "❌ Failed to fetch token: #{e.message}"
    end
  end

  def test_client_credentials_via_omniauth
    puts "\n🔐  Client-credentials (omniauth_openid_connect)"

    strategy = OmniAuth::Strategies::OpenIDConnect.new(
      nil,
      name:          :keycloak,
      issuer:        ISSUER,
      discovery:     true,
      scope:         %i[openid email profile],
      response_type: :code,
      client_options: {
        identifier:     CLIENT_ID,
        secret:         CLIENT_SECRET,
        redirect_uri:   REDIRECT_URI,
        scheme:         ISSUER_URI.scheme,
        host:           ISSUER_URI.host,
        port:           ISSUER_URI.port,
        token_endpoint: "#{ISSUER}/protocol/openid-connect/token"
      }
    )

    strategy.send(:setup_phase)   # runs discovery and finalises the client

    token = strategy.client.access_token!(
      :client_credentials,
      scope: "openid"
    )

    puts "✅  Access token received (expires in #{token.expires_in}s)"
    puts JSON.pretty_generate(
      access_token: token.access_token,
      token_type:   token.token_type,
      scope:        token.scope
    )
  rescue StandardError => e
    puts "❌  Omniauth flow failed: #{e.message}"
  end

  private

  def log_response(test_name, response)
    puts "✅ #{test_name} Status: #{response.code}"
    if response.code == "200"
      puts "📄 #{test_name} Response: #{response.body}"
    else
      puts "❌ Failed to complete #{test_name}. Please check the configuration."
    end
  end
end
