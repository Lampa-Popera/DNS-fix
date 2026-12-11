using System;
using System.Net;
using System.Diagnostics;
using System.Threading.Tasks;

namespace DNSFix
{
    public class DnsEngine
    {
        public static long MeasurePing(string domain)
        {
            var sw = Stopwatch.StartNew();
            try
            {
                var task = Dns.GetHostAddressesAsync(domain);
                if (!task.Wait(5000)) return -1;
                sw.Stop();
                return sw.ElapsedMilliseconds;
            }
            catch
            {
                sw.Stop();
                return -1;
            }
        }
    }
}