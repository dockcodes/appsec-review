require "httparty"

class Assets
  def download(params)
    File.read(File.join("/srv/uploads", params[:name]))
  end

  def preview(url)
    HTTParty.get(url, timeout: 5)
  end

  def rates
    HTTParty.get("https://api.example.com/rates", timeout: 5)
  end
end
