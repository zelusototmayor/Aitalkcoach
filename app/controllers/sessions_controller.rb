class SessionsController < ApplicationController
  before_action :set_session, only: [:show, :destroy]

  def index
    @sessions = Session.order(created_at: :desc)
  end

  def new
    @session = Session.new
  end

  def create
    @session = Session.new(session_params)
    
    if params[:original_media].present?
      @session.original_media.attach(params[:original_media])
      @session.media_kind = infer_media_kind(params[:original_media])
    end

    if @session.save
      Sessions::ProcessorJob.perform_later(@session.id)
      redirect_to @session, notice: 'Session was successfully created and is being processed.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
  end

  def destroy
    @session.destroy
    redirect_to sessions_url, notice: 'Session was successfully deleted.'
  end

  private

  def set_session
    @session = Session.find(params[:id])
  end

  def session_params
    params.require(:session).permit(:title, :language)
  end

  def infer_media_kind(file)
    content_type = file.content_type
    if content_type&.start_with?('video/')
      'video'
    elsif content_type&.start_with?('audio/')
      'audio'
    else
      params[:media_kind] || 'audio'
    end
  end
end
