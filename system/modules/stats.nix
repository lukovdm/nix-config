# argon (nix-darwin): Stats, CPU/RAM/disk/network in the menu bar.
{ ... }:
{
  homebrew.casks = [ "stats" ];

  # Written on every switch; changes made in its settings window last
  # until the next switch. Restart Stats to pick these up. Widget positions, window frames and IDs are left to the app.
  system.defaults.CustomUserPreferences."eu.exelban.Stats" = {
    setupProcess = true; # skip the first-run wizard
    runAtLoginInitialized = true;
    keep_menubar_positions = false;
    CombinedModules = false;
    CombinedModules_display = "widgets";
    CombinedModules_separator = false;

    CPU_state = true;
    CPU_widget = "bar_chart";
    CPU_bar_chart_color = "cluster";
    CPU_clustersGroup = true;
    CPU_hyperhreading = false; # sic, the app's key
    CPU_splitValue = false;
    CPU_usagePerCore = false;
    CPU_updateInterval = 1;
    CPU_updateTopInterval = 10;

    RAM_state = true;
    RAM_widget = "bar_chart";
    RAM_splitValue = true;
    RAM_combinedProcesses = false;
    RAM_updateInterval = 5;
    RAM_updateTopInterval = 5;

    Disk_state = true;
    Disk_widget = "bar_chart";
    Disk_pie_chart_monochrome = false;
    Disk_updateInterval = 60;
    SSD_bar_chart_box = true;
    SSD_bar_chart_color = "custom:#00C100FF";
    SSD_bar_chart_frame = false;

    Network_state = true;
    Network_widget = "network_chart";
    Network_base = "byte";
    Network_speedUnit = "auto";
    Network_network_chart_box = true;
    Network_network_chart_label = false;
    Network_network_chart_reverseOrder = false;
    Network_publicIP = true;
    Network_publicIPRefreshInterval = "hour";
    Network_speed_displayValue = "oi";
    Network_speed_icon = "arrows";
    Network_speed_iconColor = "default";
    Network_speed_mode = "twoRows";
    Network_speed_monochrome = false;
    Network_speed_valueColor = "none";
    Network_widgetActivationThreshold = 2;
    Network_widgetActivationThresholdSize = "MB";
    Network_widgetActivationThresholdState = false;

    Bluetooth_state = true;

    Battery_state = false;
    GPU_state = false;
    Sensors_state = false;
    Clock_state = false;
  };
}
