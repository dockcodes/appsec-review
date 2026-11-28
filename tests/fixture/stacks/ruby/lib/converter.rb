require "open3"

class Converter
  def convert(path, out)
    system("convert #{path} #{out}")
    `rm -rf #{out}`
    Open3.capture2("convert", "--", path, out)
  end

  def fetch(url)
    open(url).read
  end

  def read_local(name)
    File.open(File.join(__dir__, "templates", "#{name}.txt")).read
  end
end
