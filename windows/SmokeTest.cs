using NAudio.Wave;

static class SmokeTest
{
    internal static int Run()
    {
        // Only on a disposable runner. Do not overwrite a user's clipboard.
        if (Environment.GetEnvironmentVariable("GITHUB_ACTIONS") != "true") return 2;
        var folder = Directory.CreateTempSubdirectory("piccolo-test");
        try
        {
            if (!DiscordStart.ShouldStart(false, false, true, false)
                || !DiscordStart.ShouldStart(true, false, true, true)
                || DiscordStart.ShouldStart(true, true, true, true)
                || DiscordStart.ShouldStart(false, false, false, false))
                throw new Exception("Avvio con Discord");
            DiscordStart.Set(true);
            try
            {
                if (!DiscordStart.Enabled) throw new Exception("Registrazione avvio");
            }
            finally { DiscordStart.Set(false); }
            if (DiscordStart.Enabled) throw new Exception("Rimozione avvio");
            string wav = Path.Combine(folder.FullName, "test.wav");
            using (var file = new WaveFileWriter(wav, new WaveFormat(48000, 24, 2)))
            {
                var block = new byte[48000*6];
                new Random(42).NextBytes(block);
                for (int i=0; i<90; i++) file.Write(block,0,block.Length);
            }
            var mp3 = ConvertFile.Prepare(wav);
            if (mp3 == wav || new FileInfo(mp3).Length is < 3_000_000 or > 19_800_000)
                throw new Exception("Conversione WAV fallita");
            using (var stream = File.OpenRead(mp3))
                if (Mp3Frame.LoadFromStream(stream) == null) throw new Exception("MP3 non valido");
            string bmp = Path.Combine(folder.FullName, "test.bmp");
            using (var image = new Bitmap(3400,2400)) image.Save(bmp, System.Drawing.Imaging.ImageFormat.Bmp);
            var photo = ConvertFile.Prepare(bmp);
            if (photo == bmp || new FileInfo(photo).Length > 19_800_000 || ConvertFile.Prepare(photo) != photo)
                throw new Exception("Conversione foto fallita");
            using (var image = Image.FromFile(photo))
                if (image.Width != 3400) throw new Exception("Dimensioni inattese");
            using var panel = new DropPanel();
            panel.Show();
            Application.DoEvents();
            if (!panel.Visible || !panel.AllowDrop || Piccolo.IsDiscord(panel.Handle))
                throw new Exception("Riquadro non valido");
            var target = DiscordPaste.Capture(panel.Handle) ?? throw new Exception("Finestra assente");
            if (!target.Matches(panel.Handle, 1, 1) || target.Matches(panel.Handle, 1, 2)
                || target.Matches(IntPtr.Zero, 1, 1))
                throw new Exception("Verifica destinazione fallita");
            panel.Text = "Altra chat";
            if (target.Matches(panel.Handle, 1, 1)) throw new Exception("Titolo cambiato");
            Piccolo.Copy([mp3,photo]);
            var files = Clipboard.GetFileDropList();
            if (files.Count != 2 || files[0] != mp3 || files[1] != photo)
                throw new Exception("Appunti non validi");
            return 0;
        }
        catch (Exception e) { File.WriteAllText("smoke-error.txt", e.ToString()); return 1; }
        finally { folder.Delete(true); }
    }
}
