# frozen_string_literal: true

# Custom S3 HTTP Client Implementation
# A lightweight, dependency-free alternative to the AWS SDK for S3/MinIO operations.
# Implements AWS Signature Version 4 authentication and handles HTTP communication.

require "net/http"
require "uri"
require "openssl"
require "digest"
require "cgi"
require "stringio"

module S3
  class HttpClient
    # AWS Signature Version 4 constants
    ALGORITHM = "AWS4-HMAC-SHA256"
    SERVICE = "s3"
    TERMINATION_STRING = "aws4_request"
    
    # Initialize the S3 HTTP client
    # @param access_key_id [String] AWS/MinIO access key ID
    # @param secret_access_key [String] AWS/MinIO secret access key
    # @param region [String] AWS region (e.g., "us-east-1")
    # @param endpoint [String] S3/MinIO endpoint URL
    # @param force_path_style [Boolean] Use path-style URLs instead of virtual-hosted-style
    def initialize(access_key_id:, secret_access_key:, region:, endpoint:, force_path_style: true)
      @access_key_id = access_key_id
      @secret_access_key = secret_access_key
      @region = region
      @endpoint = endpoint
      @force_path_style = force_path_style
      
      validate_credentials!
    end

    # Store an object in S3/MinIO bucket
    # @param bucket [String] Name of the S3 bucket
    # @param key [String] Object key (file path) in the bucket
    # @param body [String] Binary data to store
    # @param content_type [String] MIME type of the content
    # @return [Net::HTTPResponse] HTTP response
    def put_object(bucket:, key:, body:, content_type: "application/octet-stream")
      headers = {
        "Content-Type" => content_type,
        "Content-Length" => body.bytesize.to_s
      }
      
      make_request("PUT", bucket, key, body: body, headers: headers)
    end

    # Retrieve an object from S3/MinIO bucket
    # @param bucket [String] Name of the S3 bucket
    # @param key [String] Object key (file path) in the bucket
    # @return [Struct] Object with body attribute containing StringIO
    def get_object(bucket:, key:)
      response = make_request("GET", bucket, key)
      
      # Return a struct that mimics AWS SDK's response format
      Struct.new(:body).new(StringIO.new(response.body))
    end

    # Check if an object exists in S3/MinIO bucket (metadata only)
    # @param bucket [String] Name of the S3 bucket
    # @param key [String] Object key (file path) in the bucket
    # @return [Net::HTTPResponse] HTTP response
    def head_object(bucket:, key:)
      make_request("HEAD", bucket, key)
    end

    # Delete an object from S3/MinIO bucket
    # @param bucket [String] Name of the S3 bucket
    # @param key [String] Object key (file path) in the bucket
    # @return [Net::HTTPResponse] HTTP response
    def delete_object(bucket:, key:)
      make_request("DELETE", bucket, key)
    end

    # Check if a bucket exists
    # @param bucket [String] Name of the S3 bucket
    # @return [Net::HTTPResponse] HTTP response
    def head_bucket(bucket:)
      make_request("HEAD", bucket)
    end

    # Create a new bucket
    # @param bucket [String] Name of the S3 bucket to create
    # @return [Net::HTTPResponse] HTTP response
    def create_bucket(bucket:)
      make_request("PUT", bucket)
    end

    private

    # Validate that required credentials are present
    # @raise [ArgumentError] If credentials are missing
    def validate_credentials!
      if @access_key_id.blank? || @secret_access_key.blank?
        raise ArgumentError, "Access key ID and secret access key are required"
      end
      
      if @endpoint.blank?
        raise ArgumentError, "Endpoint is required"
      end
    end

    # Main method that handles all S3 HTTP requests
    # @param method [String] HTTP method (GET, PUT, POST, HEAD, DELETE)
    # @param bucket [String] S3 bucket name
    # @param key [String] Object key (optional for bucket operations)
    # @param body [String] Request body (for PUT/POST operations)
    # @param headers [Hash] Additional HTTP headers
    # @return [Net::HTTPResponse] HTTP response object
    def make_request(method, bucket, key = nil, body: "", headers: {})
      uri = build_uri(bucket, key)
      timestamp = generate_timestamp
      
      # Prepare request data
      payload = body || ""
      payload_hash = Digest::SHA256.hexdigest(payload)
      
      # Build headers
      request_headers = build_headers(uri, timestamp, payload_hash, headers)
      
      # Sign the request
      signed_headers = sign_request(method, uri, request_headers, payload_hash, timestamp)
      
      # Send the request
      send_http_request(method, uri, signed_headers, payload)
    end

    # Generate timestamp for AWS Signature V4
    # @return [Hash] Hash with amz_date and date_stamp
    def generate_timestamp
      now = Time.now.utc
      {
        amz_date: now.strftime("%Y%m%dT%H%M%SZ"),
        date_stamp: now.strftime("%Y%m%d")
      }
    end

    # Build required headers for AWS Signature V4
    # @param uri [URI] Target URI
    # @param timestamp [Hash] Timestamp information
    # @param payload_hash [String] SHA256 hash of request body
    # @param additional_headers [Hash] Additional headers
    # @return [Hash] Complete headers hash
    def build_headers(uri, timestamp, payload_hash, additional_headers)
      {
        "Host" => host_header(uri),
        "x-amz-content-sha256" => payload_hash,
        "x-amz-date" => timestamp[:amz_date]
      }.merge(additional_headers)
    end

    # Send HTTP request using Net::HTTP
    # @param method [String] HTTP method
    # @param uri [URI] Target URI
    # @param headers [Hash] Request headers
    # @param body [String] Request body
    # @return [Net::HTTPResponse] HTTP response
    def send_http_request(method, uri, headers, body)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.read_timeout = 30
      http.open_timeout = 10
      
      request = create_http_request(method, uri)
      
      # Add headers
      headers.each { |key, value| request[key] = value }
      
      # Set body if present
      request.body = body unless body.empty?
      
      # Send request
      response = http.request(request)
      
      # Check for errors
      handle_response(response)
      
      response
    end

    # Create appropriate HTTP request object
    # @param method [String] HTTP method
    # @param uri [URI] Target URI
    # @return [Net::HTTPRequest] HTTP request object
    def create_http_request(method, uri)
      request_path = uri.path
      request_path += "?#{uri.query}" if uri.query
      
      case method.upcase
      when "GET"
        Net::HTTP::Get.new(request_path)
      when "PUT"
        Net::HTTP::Put.new(request_path)
      when "POST"
        Net::HTTP::Post.new(request_path)
      when "HEAD"
        Net::HTTP::Head.new(request_path)
      when "DELETE"
        Net::HTTP::Delete.new(request_path)
      else
        raise ArgumentError, "Unsupported HTTP method: #{method}"
      end
    end

    # Handle HTTP response and raise errors for non-success status codes
    # @param response [Net::HTTPResponse] HTTP response
    # @raise [StandardError] If response indicates an error
    def handle_response(response)
      return if response.code.to_i.between?(200, 299)
      
      error_message = "S3 HTTP error #{response.code}"
      error_message += ": #{response.body}" if response.body && !response.body.empty?
      
      raise StandardError, error_message
    end

    # Build the target URI for S3 requests
    # @param bucket [String] S3 bucket name
    # @param key [String] Object key (optional)
    # @return [URI::Generic] Complete URI for the request
    def build_uri(bucket, key)
      base_uri = URI.parse(@endpoint)
      
      if @force_path_style
        # Path-style: https://s3.amazonaws.com/bucket/key
        path = "/#{bucket}"
        path += "/#{key}" if key
      else
        # Virtual-hosted-style: https://bucket.s3.amazonaws.com/key
        base_uri.host = "#{bucket}.#{base_uri.host}"
        path = key ? "/#{key}" : "/"
      end
      
      URI::Generic.build(
        scheme: base_uri.scheme,
        host: base_uri.host,
        port: base_uri.port,
        path: path
      )
    end

    # Generate the Host header value
    # @param uri [URI] Target URI
    # @return [String] Host header value
    def host_header(uri)
      if uri.port && ![80, 443].include?(uri.port)
        "#{uri.host}:#{uri.port}"
      else
        uri.host
      end
    end

    # Sign the request using AWS Signature Version 4
    # @param method [String] HTTP method
    # @param uri [URI] Target URI
    # @param headers [Hash] Request headers
    # @param payload_hash [String] SHA256 hash of request body
    # @param timestamp [Hash] Timestamp information
    # @return [Hash] Headers with Authorization header added
    def sign_request(method, uri, headers, payload_hash, timestamp)
      # Create canonical request
      canonical_request = create_canonical_request(method, uri, headers, payload_hash)
      
      # Create string to sign
      string_to_sign = create_string_to_sign(canonical_request, timestamp)
      
      # Generate signature
      signature = generate_signature(string_to_sign, timestamp[:date_stamp])
      
      # Add Authorization header
      authorization_header = create_authorization_header(signature, timestamp[:date_stamp], headers)
      
      headers.merge("Authorization" => authorization_header)
    end

    # Create canonical request for AWS Signature V4
    # @param method [String] HTTP method
    # @param uri [URI] Target URI
    # @param headers [Hash] Request headers
    # @param payload_hash [String] SHA256 hash of request body
    # @return [String] Canonical request string
    def create_canonical_request(method, uri, headers, payload_hash)
      canonical_uri = canonicalize_uri(uri.path)
      canonical_query = canonicalize_query(uri.query)
      canonical_headers = canonicalize_headers(headers)
      signed_headers = signed_headers_list(headers)
      
      [
        method.upcase,
        canonical_uri,
        canonical_query,
        canonical_headers,
        signed_headers,
        payload_hash
      ].join("\n")
    end

    # Canonicalize URI path
    # @param path [String] URI path
    # @return [String] Canonical URI path
    def canonicalize_uri(path)
      return "/" if path.empty?
      
      # URL encode the path
      encoded_path = path.split("/").map { |segment| CGI.escape(segment) }.join("/")
      encoded_path = "/" + encoded_path unless encoded_path.start_with?("/")
      
      encoded_path
    end

    # Canonicalize query string
    # @param query [String] Query string
    # @return [String] Canonical query string
    def canonicalize_query(query)
      return "" if query.nil? || query.empty?
      
      query.split("&").sort.join("&")
    end

    # Canonicalize headers
    # @param headers [Hash] Request headers
    # @return [String] Canonical headers string
    def canonicalize_headers(headers)
      headers
        .transform_keys(&:downcase)
        .sort
        .map { |key, value| "#{key}:#{value.to_s.strip}" }
        .join("\n") + "\n"
    end

    # Create signed headers list
    # @param headers [Hash] Request headers
    # @return [String] Semicolon-separated list of signed headers
    def signed_headers_list(headers)
      headers.keys.map(&:downcase).sort.join(";")
    end

    # Create string to sign for AWS Signature V4
    # @param canonical_request [String] Canonical request string
    # @param timestamp [Hash] Timestamp information
    # @return [String] String to sign
    def create_string_to_sign(canonical_request, timestamp)
      credential_scope = "#{timestamp[:date_stamp]}/#{@region}/#{SERVICE}/#{TERMINATION_STRING}"
      
      [
        ALGORITHM,
        timestamp[:amz_date],
        credential_scope,
        Digest::SHA256.hexdigest(canonical_request)
      ].join("\n")
    end

    # Generate AWS Signature V4 signature
    # @param string_to_sign [String] String to sign
    # @param date_stamp [String] Date stamp
    # @return [String] Hexadecimal signature
    def generate_signature(string_to_sign, date_stamp)
      signing_key = derive_signing_key(date_stamp)
      OpenSSL::HMAC.hexdigest("SHA256", signing_key, string_to_sign)
    end

    # Derive signing key using AWS Signature V4 process
    # @param date_stamp [String] Date stamp
    # @return [String] Binary signing key
    def derive_signing_key(date_stamp)
      k_date = hmac_sha256("AWS4#{@secret_access_key}", date_stamp)
      k_region = hmac_sha256(k_date, @region)
      k_service = hmac_sha256(k_region, SERVICE)
      hmac_sha256(k_service, TERMINATION_STRING)
    end

    # Create Authorization header
    # @param signature [String] Generated signature
    # @param date_stamp [String] Date stamp
    # @param headers [Hash] Request headers
    # @return [String] Authorization header value
    def create_authorization_header(signature, date_stamp, headers)
      credential_scope = "#{date_stamp}/#{@region}/#{SERVICE}/#{TERMINATION_STRING}"
      signed_headers = signed_headers_list(headers)
      
      "#{ALGORITHM} Credential=#{@access_key_id}/#{credential_scope}, " \
      "SignedHeaders=#{signed_headers}, Signature=#{signature}"
    end

    # Helper method for HMAC-SHA256 operations
    # @param key [String] HMAC key
    # @param data [String] Data to sign
    # @return [String] Binary HMAC result
    def hmac_sha256(key, data)
      OpenSSL::HMAC.digest("SHA256", key, data)
    end
  end
end