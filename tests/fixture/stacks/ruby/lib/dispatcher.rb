require "erb"

class Dispatcher
  ALLOWED = { "pdf" => PdfExport, "csv" => CsvExport }.freeze

  def run(params)
    exporter = params[:type].constantize
    exporter.public_send(params[:method])
    ALLOWED.fetch(params[:type]).new.call
  end

  def render_template(params)
    ERB.new(params[:template]).result(binding)
  end

  def render_file(path)
    ERB.new(File.read(path)).result(binding)
  end
end
