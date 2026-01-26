require "open3"
require "rbconfig"

class FolderPicker
  def self.pick
    case RbConfig::CONFIG["host_os"]
    when /darwin/
      pick_macos
    when /mswin|mingw|cygwin/
      pick_windows
    else
      pick_linux
    end
  end

  def self.pick_macos
    stdout, stderr, status = Open3.capture3(
      "osascript",
      "-e",
      'POSIX path of (choose folder with prompt "Select project folder")'
    )
    return [stdout.strip, nil] if status.success? && stdout.strip.present?

    [nil, stderr.strip.presence || "Folder picker cancelled."]
  end

  def self.pick_windows
    command = <<~POWERSHELL
      Add-Type -AssemblyName System.Windows.Forms
      $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
      if ($dialog.ShowDialog() -eq 'OK') { $dialog.SelectedPath }
    POWERSHELL
    stdout, stderr, status = Open3.capture3("powershell", "-NoProfile", "-Command", command)
    return [stdout.strip, nil] if status.success? && stdout.strip.present?

    [nil, stderr.strip.presence || "Folder picker cancelled."]
  end

  def self.pick_linux
    return [nil, "Folder picker not available."] unless system("which", "zenity", out: File::NULL, err: File::NULL)

    stdout, stderr, status = Open3.capture3("zenity", "--file-selection", "--directory", "--title=Select project folder")
    return [stdout.strip, nil] if status.success? && stdout.strip.present?

    [nil, stderr.strip.presence || "Folder picker cancelled."]
  end
end
