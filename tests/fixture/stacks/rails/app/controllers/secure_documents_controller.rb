class SecureDocumentsController < ApplicationController
  def show
    @document = policy_scope(Document).find(params[:id])
    authorize @document
    render partial: "document", locals: { document: @document }
  end
end
