class Api::SessionsController < ApplicationController
  before_action :set_session

  def timeline
    if @session.processing_state == "done"
      analysis = @session.analysis_data
      
      render json: {
        duration_ms: analysis['duration_ms'],
        words: analysis['words'] || [],
        fillers: analysis['fillers'] || [],
        metrics: analysis['metrics'] || {}
      }
    else
      render json: {
        duration_ms: 0,
        words: [],
        fillers: [],
        metrics: {}
      }
    end
  end

  def export
    if @session.processing_state == "done"
      analysis = @session.analysis_data
      
      send_data analysis.to_json,
                filename: "analysis_session_#{@session.id}.json",
                type: 'application/json',
                disposition: 'attachment'
    else
      render json: { error: "Session not yet processed" }, status: :unprocessable_entity
    end
  end

  private

  def set_session
    @session = Session.find(params[:id])
  end
end