class Projects::Apps::RestartsController < Projects::Apps::BaseController
  def create
    Operations::Apps::Restart.run_later!(@app.server, @app)
    render turbo_stream: stream_toast("Restart scheduled")
  end
end
