using System;
using System.IO;
using System.Net;

namespace DNSFix
{
    public class ConfigValidator
    {
        public static string ValidateFile(string filePath)
        {
            if (!File.Exists(filePath)) return "ERROR: Config file not found!";
            
            string[] lines = File.ReadAllLines(filePath);
            int lineNum = 0;
            foreach (string line in lines)
            {
                lineNum++;
                if (line.Trim() == "") continue;
                
                string[] parts = line.Split(',');
                if (parts.Length < 4) return "ERROR: Line " + lineNum + " - missing parameters.";
                
                IPAddress ip;
                if (!IPAddress.TryParse(parts[2].Trim(), out ip)) 
                    return "ERROR: Line " + lineNum + " - invalid Primary IP: " + parts[2];
                
                if (parts[3].Trim() != "")
                {
                    if (!IPAddress.TryParse(parts[3].Trim(), out ip)) 
                        return "ERROR: Line " + lineNum + " - invalid Secondary IP: " + parts[3];
                }
            }
            return "OK";
        }
    }
}