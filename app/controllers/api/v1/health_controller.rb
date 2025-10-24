module Api
  module V1
    # Health check controller for API monitoring
    class HealthController < ApplicationController
      # GET /api/v1/health
      # Returns application health status without database dependency
      def show
        render json: {
          status: 'ok',
          timestamp: Time.current.iso8601,
          version: '1.0.0',
          environment: Rails.env,
          uptime: uptime_seconds
        }, status: :ok
      end
      
      private
      
      # Calculate application uptime in seconds
      def uptime_seconds
        @uptime_seconds ||= Time.current.to_i - Rails.application.config.boot_time.to_i
      end
    end
  end
end
