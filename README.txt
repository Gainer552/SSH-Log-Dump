                 ssh Log Dump

Description
ssh Log Dump is a lightweight, SOC-grade Bash utility that aggregates and correlates
SSH authentication logs and user shell histories into a single, structured CSV report.

It is designed for incident responders, forensic analysts, and system administrators
who need to quickly extract meaningful insight from SSH session activity and shell
command history.

Features
• Parses /var/log/auth.log or /var/log/secure for:
    - SSH logins (password or key-based).
    - Failed logins.
    - Session opens/closes and disconnects.

• Collects per-user shell history from:
    - ~/.bash_history (and similar).
    - Supports timestamped histories (#<epoch> lines).

• Merges all data into one unified CSV file with fields:
    event_time, category, user, src_ip, pid_or_sess,
    command_or_message, source_file, notes.

• Optional `--since YYYY-MM-DD` flag to filter by date.

• Requires only standard GNU/Linux utilities (awk, sed, date, stat, etc.)

Example Usage
Default (output to ssh_bash.csv):
    sudo ./ssh_log_dump.sh

With output filename and date filter:
    sudo ./ssh_log_dump.sh -o report.csv --since 2025-10-01

Example Output
event_time,category,user,src_ip,pid_or_sess,command_or_message,source_file,notes
2025-10-06T03:17:44Z,SSH_LOGIN,root,192.168.0.11,1234,"Accepted password","/var/log/auth.log","parsed_from_authlog"
2025-10-06T03:18:02Z,BASH_CMD,root,,"","cat /etc/passwd","/root/.bash_history","history_line"

Ideal For
• Security Operations Centers (SOC)
• Incident Response (IR)
• Forensic Analysis
• Compliance & Audit Logging
• General Linux Security Monitoring

Installation
1. Copy ssh_log_dump.sh to your system and make it executable:
       chmod +x ssh_log_dump.sh
2. (Optional) Move it into your PATH:
       sudo mv ssh_log_dump.sh /usr/local/bin/
3. Run as root or with sudo to ensure full log and history access.

Output
The resulting CSV file can be opened in Excel, imported into Splunk,
Elastic, or any SIEM, or parsed for further automation.

Roadmap
• Add JSON output for SIEM ingestion.
• Add zsh and fish shell history support.
• Add real-time monitoring / streaming mode.
