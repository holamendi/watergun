class OperationRerunsController < ApplicationController
  def create
    operation = Current.server.operations.find(params[:operation_id])

    if operation.rerunnable?
      redirect_to operation.rerun_later!, notice: "Re-run queued", status: :see_other
    else
      redirect_to operation, alert: "This action can't be re-run", status: :see_other
    end
  end
end
