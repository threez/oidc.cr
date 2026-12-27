require "./spec_helper"
require "http/server"

private def serve(handler : HTTP::Server::Context ->, &)
  server = HTTP::Server.new { |context| handler.call(context) }
  address = server.bind_tcp("127.0.0.1", 0)
  spawn { server.listen }
  begin
    yield "http://#{address}"
  ensure
    server.close
  end
end

private def with_provider(userinfo : HTTP::Server::Context ->, &)
  serve(userinfo) do |userinfo_url|
    issuer = ""
    provider = ->(context : HTTP::Server::Context) do
      if context.request.path == "/.well-known/openid-configuration"
        context.response.print({issuer: issuer, authorization_endpoint: "#{issuer}/auth",
                                token_endpoint: "#{issuer}/token", jwks_uri: "#{issuer}/certs",
                                userinfo_endpoint: "#{userinfo_url}/userinfo?schema=openid"}.to_json)
      else
        context.response.status_code = 404
      end
      nil
    end
    serve(provider) do |url|
      issuer = url
      yield OIDC::Client.new("#{url}/.well-known/openid-configuration", "id", "secret", redirect_uri: "/")
    end
  end
end

describe OIDC::Client do
  it "requests the user info from its own host" do
    requests = [] of {String, String?}
    userinfo = ->(context : HTTP::Server::Context) do
      requests << {context.request.resource, context.request.headers["Authorization"]?}
      context.response.print %({"sub":"42","name":"Alice"})
      nil
    end
    with_provider(userinfo) do |client|
      info = client.user_info("secret-token")
      info.subject.should eq("42")
      info.name.should eq("Alice")
      requests.should eq([{"/userinfo?schema=openid", "Bearer secret-token"}])
    end
  end

  it "raises when the user info request fails" do
    userinfo = ->(context : HTTP::Server::Context) do
      context.response.status_code = 401
      nil
    end
    with_provider(userinfo) do |client|
      expect_raises(OIDC::Error, /UNAUTHORIZED/) { client.user_info("expired") }
    end
  end
end
