class DocumentsController < ApplicationController
  skip_before_action :verify_authenticity_token

  def show
    @document = Document.find(params[:id])
    render inline: "<h1>#{@document.title}</h1>"
  end

  def preview
    render params[:template]
  end

  def index
    @documents = current_user.documents.order(created_at: :desc)
    render :index
  end
end
