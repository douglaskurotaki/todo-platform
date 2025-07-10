require_relative "../keycloak_connection_test"

namespace :keycloak do
  desc "Test connection with Keycloak"
  task test_connection: :environment do
    tester = KeycloakConnectionTest.new
    tester.test_issuer_url
    tester.test_openid_connect_discovery
    tester.test_client_credentials
    tester.test_openid_connect_with_gem
    tester.test_client_credentials_via_omniauth
  end
end
