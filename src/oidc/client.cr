require "oauth2"
require "http/client"
require "json"

class OIDC::Client < OAuth2::Client
  getter config : OIDC::Configuration

  DEFAULT_HEADERS = HTTP::Headers{
    "Accept"     => "application/json",
    "User-Agent" => "oidc.cr/#{VERSION} Crystal/#{Crystal::VERSION}",
  }

  def self.get_wellknown(url : String) : Configuration
    response = HTTP::Client.get(url)
    raise Error.new("unable to get #{url}") if response.status_code != 200
    Configuration.from_json(response.body)
  end

  def initialize(@url : String, client_id : String, client_secret : String, *, redirect_uri : String)
    @config = self.class.get_wellknown(@url)
    token_uri = @config.token_endpoint || raise Error.new("no token_endpoint in #{@url}")
    super(@config.issuer, client_id, client_secret,
      authorize_uri: @config.authorization_endpoint,
      token_uri: token_uri,
      redirect_uri: redirect_uri)
  end

  def user_info(access_token : String, *, user_info_class uic = UserInfo)
    at = OAuth2::AccessToken::Bearer.new(access_token, 1)
    user_info(at, user_info_class: uic)
  end

  def user_info(access_token : OAuth2::AccessToken, *, user_info_class = UserInfo)
    userinfo_endpoint = @config.userinfo_endpoint || raise Error.new("no userinfo_endpoint in #{@url}")
    uri = URI.parse(userinfo_endpoint)
    request = HTTP::Request.new("POST", uri.request_target, DEFAULT_HEADERS)
    access_token.authenticate(request, uri.scheme == "https")

    # the endpoint may live on a different host than the token endpoint
    client = http_client
    client = HTTP::Client.new(uri) unless same_server?(client, uri)
    begin
      response = client.exec(request)
    ensure
      client.close unless client == @http_client
    end

    if response.status_code != 200
      raise Error.new("#{response.status} #{response.body}")
    end

    user_info_class.from_json(response.body)
  end

  private def same_server?(client : HTTP::Client, uri : URI) : Bool
    client.host == uri.hostname && client.port == (uri.port || URI.default_port(uri.scheme || ""))
  end
end
