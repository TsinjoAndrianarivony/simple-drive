class ApplicationController < ActionController::API
  # Include common modules for API functionality
  include ActionController::HttpAuthentication::Token::ControllerMethods

  # Handle exceptions globally
  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from Storage::Error::StorageError, with: :handle_storage_error

  private

  # Handle 404 Not Found errors
  def not_found(exception)
    render json: { error: "Resource not found", message: exception.message }, status: :not_found
  end

  # Handle 422 Unprocessable Entity errors
  def unprocessable_entity(exception)
    render json: { error: "Validation failed", message: exception.message }, status: :unprocessable_entity
  end

  # Handle 400 Bad Request errors
  def bad_request(exception)
    render json: { error: "Bad request", message: exception.message }, status: :bad_request
  end

  # Handle storage errors with appropriate status codes
  def handle_storage_error(exception)
    render json: {
      error: exception.error_message,
      message: exception.message
    }, status: exception.status_code
  end

  # Authenticate user with token (override in controllers that need authentication)
  def authenticate_user!
    authenticate_token || render_unauthorized
  end

  # Authenticate token from header
  def authenticate_token
    authenticate_with_http_token do |token, options|
      # TODO: Implement your token authentication logic here
      # For now, we'll skip authentication
      true
    end
  end

  # Render unauthorized response
  def render_unauthorized
    render json: { error: "Unauthorized" }, status: :unauthorized
  end
end
