using System.Drawing.Imaging;
using NAudio.Lame;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;

static class ConvertFile
{
    const long Target = 19_800_000;
    static readonly string Root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Piccolo", "Cache");

    public static void Clean()
    {
        if (!Directory.Exists(Root)) return;
        foreach (var path in Directory.GetDirectories(Root))
        {
            if (!Guid.TryParseExact(Path.GetFileName(path), "N", out _) ||
                Directory.GetCreationTimeUtc(path) > DateTime.UtcNow.AddDays(-7)) continue;
            try { Directory.Delete(path, true); } catch (IOException) { } catch (UnauthorizedAccessException) { }
        }
    }

    public static string Prepare(string input)
    {
        var size = new FileInfo(input).Length;
        if (size == 0) throw new InvalidDataException("File vuoto.");
        if (size <= 20_000_000) return input;
        string folder = Path.Combine(Root, Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(folder);
        string dest = Path.Combine(folder, Path.GetFileNameWithoutExtension(input) + "-piccolo");
        try
        {
            string result = Path.GetExtension(input).ToLowerInvariant() switch
            {
                ".wav" or ".wave" => Audio(input, dest + ".mp3"),
                ".jpeg" or ".jpg" or ".png" or ".bmp" or ".tiff" or ".tif" => Photo(input, dest),
                _ => throw new InvalidDataException("Scegli un WAV, JPEG, PNG, BMP o TIFF.")
            };
            if (new FileInfo(result).Length is <= 0 or > Target)
                throw new InvalidDataException("File troppo grande. Prova a dividerlo.");
            return result;
        }
        catch
        {
            Directory.Delete(folder, true);
            throw;
        }
    }

    static string Audio(string input, string output)
    {
        using var source = new WaveFileReader(input);
        if (source.WaveFormat.Channels is < 1 or > 2)
            throw new InvalidDataException("Usa un WAV mono o stereo.");
        var rate = new[] {320,256,224,192,160,128,112,96,80,64,56,48,40,32}
            .FirstOrDefault(k => k * 125 * source.TotalTime.TotalSeconds < Target - 32_768);
        if (rate == 0) throw new InvalidDataException("WAV troppo lungo. Dividilo in più parti.");
        ISampleProvider samples = source.ToSampleProvider();
        if (samples.WaveFormat.SampleRate != 44100)
            samples = new WdlResamplingSampleProvider(samples, 44100);
        var pcm = new SampleToWaveProvider16(samples);
        using var writer = new LameMP3FileWriter(output, pcm.WaveFormat, rate);
        var buffer = new byte[65536];
        int n;
        while ((n = pcm.Read(buffer, 0, buffer.Length)) > 0) writer.Write(buffer, 0, n);
        return output;
    }

    static string Photo(string input, string dest)
    {
        using var source = Image.FromFile(input);
        if (source.GetFrameCount(new FrameDimension(source.FrameDimensionsList[0])) != 1)
            throw new InvalidDataException("Scegli una foto singola.");
        if (source.GetPropertyItemOrDefault() is byte orientation && orientation is >= 2 and <= 8)
            source.RotateFlip(new[] { RotateFlipType.RotateNoneFlipNone, RotateFlipType.RotateNoneFlipX,
                RotateFlipType.Rotate180FlipNone, RotateFlipType.Rotate180FlipX, RotateFlipType.Rotate90FlipX,
                RotateFlipType.Rotate90FlipNone, RotateFlipType.Rotate270FlipX, RotateFlipType.Rotate270FlipNone }[orientation-1]);
        var alpha = Image.IsAlphaPixelFormat(source.PixelFormat);
        var output = dest + (alpha ? ".png" : ".jpg");
        var jpeg = ImageCodecInfo.GetImageEncoders().First(x => x.FormatID == ImageFormat.Jpeg.Guid);
        var scale = Math.Min(1, 8192.0 / Math.Max(source.Width, source.Height));
        for (int attempt = 0; attempt < 12; attempt++, scale *= .78)
        {
            using var image = new Bitmap(source, Math.Max(1,(int)(source.Width*scale)), Math.Max(1,(int)(source.Height*scale)));
            if (alpha)
            {
                image.Save(output, ImageFormat.Png);
                if (new FileInfo(output).Length <= Target) return output;
                continue;
            }
            foreach (long quality in new long[]{95, 88, 78})
            {
                using var args = new EncoderParameters(1);
                args.Param[0] = new EncoderParameter(Encoder.Quality, quality);
                image.Save(output, jpeg, args);
                if (new FileInfo(output).Length <= Target) return output;
            }
        }
        throw new InvalidDataException("Impossibile ridurre la foto.");
    }

    static byte? GetPropertyItemOrDefault(this Image image) =>
        image.PropertyIdList.Contains(0x112) ? image.GetPropertyItem(0x112)?.Value?.FirstOrDefault() : null;
}
