namespace Acme.Web.Services;

public class ImportService
{
    public object Load(Stream s)
    {
        var bf = new BinaryFormatter();
        var settings = new JsonSerializerSettings { TypeNameHandling = TypeNameHandling.Auto };
        var safeSettings = new JsonSerializerSettings { TypeNameHandling = TypeNameHandling.None };
        var xml = new XmlDocument { XmlResolver = new XmlUrlResolver() };
        var rs = new XmlReaderSettings { DtdProcessing = DtdProcessing.Parse };
        var prohibit = new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit };
        Process.Start("cmd.exe", "/c convert " + s);
        var psi = new ProcessStartInfo { FileName = "/usr/bin/convert", UseShellExecute = false };
        psi.ArgumentList.Add("input.png");
        return bf.Deserialize(s);
    }

    public void Unzip(ZipArchive zip, string dest)
    {
        foreach (var entry in zip.Entries) entry.ExtractToFile(Path.Combine(dest, entry.FullName));
        ZipFile.ExtractToDirectory("in.zip", dest);
    }
}
