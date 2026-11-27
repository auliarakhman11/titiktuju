using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class ImageProcessor
{
    public static void RemoveBackground(string srcFile, string dstFile)
    {
        using (Bitmap src = new Bitmap(srcFile))
        {
            int w = src.Width;
            int h = src.Height;
            Rectangle rect = new Rectangle(0, 0, w, h);
            Bitmap dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            
            BitmapData srcData = src.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            BitmapData dstData = dst.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
            
            int bytes = Math.Abs(srcData.Stride) * h;
            byte[] buffer = new byte[bytes];
            Marshal.Copy(srcData.Scan0, buffer, 0, bytes);
            
            bool[] isBg = new bool[w * h];
            bool[] visited = new bool[w * h];
            Queue<int> q = new Queue<int>();
            
            // Seed borders
            for (int x = 0; x < w; x++)
            {
                int top = x;
                int bot = (h - 1) * w + x;
                q.Enqueue(top); visited[top] = true;
                q.Enqueue(bot); visited[bot] = true;
            }
            for (int y = 0; y < h; y++)
            {
                int left = y * w;
                int right = y * w + (w - 1);
                q.Enqueue(left); visited[left] = true;
                q.Enqueue(right); visited[right] = true;
            }
            
            while (q.Count > 0)
            {
                int idx = q.Dequeue();
                int bIdx = idx * 4;
                byte b = buffer[bIdx];
                byte g = buffer[bIdx + 1];
                byte r = buffer[bIdx + 2];
                
                // If close to white (R,G,B > 240)
                if (r > 240 && g > 240 && b > 240)
                {
                    isBg[idx] = true;
                    int cy = idx / w;
                    int cx = idx % w;
                    
                    if (cx > 0) { int n = idx - 1; if (!visited[n]) { visited[n] = true; q.Enqueue(n); } }
                    if (cx < w - 1) { int n = idx + 1; if (!visited[n]) { visited[n] = true; q.Enqueue(n); } }
                    if (cy > 0) { int n = idx - w; if (!visited[n]) { visited[n] = true; q.Enqueue(n); } }
                    if (cy < h - 1) { int n = idx + w; if (!visited[n]) { visited[n] = true; q.Enqueue(n); } }
                }
            }
            
            for (int i = 0; i < w * h; i++)
            {
                int bIdx = i * 4;
                if (isBg[i])
                {
                    buffer[bIdx + 3] = 0; // Alpha = 0
                }
            }
            
            Marshal.Copy(buffer, 0, dstData.Scan0, bytes);
            src.UnlockBits(srcData);
            dst.UnlockBits(dstData);
            
            dst.Save(dstFile, ImageFormat.Png);
            dst.Dispose();
        }
    }
}
