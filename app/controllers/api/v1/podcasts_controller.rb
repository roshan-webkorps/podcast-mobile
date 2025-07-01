class Api::V1::PodcastsController < ApplicationController
  before_action :authenticate_api_key

  def index
    s3 = Aws::S3::Resource.new(region: "us-east-1")
    bucket = s3.bucket("podcast-mobile")
    podcasts = {}

    bucket.objects.each do |object|
      next unless object.key.start_with?("Podcasts/")

      folder_name = object.key.split("/")[1]

      podcasts[folder_name] ||= { image: [], audio: [] }

      if object.key.end_with?(".jpg", ".jpeg", ".png")
        podcasts[folder_name][:image] << object.presigned_url(:get)
      elsif object.key.end_with?(".mp3", ".wav", ".m4a")
        podcasts[folder_name][:audio] << object.presigned_url(:get)
      end
    end

    podcasts.reject! { |folder, data| data[:image].empty? && data[:audio].empty? }

    render json: { podcasts: podcasts }
  end


  private

  def authenticate_api_key
    api_key = request.headers["X-API-KEY"]

    if api_key != ENV["API_KEY"]
      render json: { error: "Unauthorized" }, status: :unauthorized
    end
  end
end
