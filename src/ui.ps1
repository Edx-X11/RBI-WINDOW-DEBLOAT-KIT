# RBI Window Debloat Kit - WPF interface.
# Long jobs run in a background runspace (every *-Rbi* function is copied into it); a DispatcherTimer moves their
# log lines and progress into the drawer, so the window never freezes.

function Get-RbiMainXaml {
    $brushes = Get-RbiThemeBrushXaml 'rose'
    $styles = Get-RbiThemeStyleXaml
    $tabBody = @'
          <Grid Margin="0,14,0,0">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <WrapPanel x:Name="{0}Actions" Margin="0,0,0,6"/>
            <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
              <WrapPanel x:Name="{0}Panel" Margin="0,4,0,8"/>
            </ScrollViewer>
          </Grid>
'@
    $t = @{}
    foreach ($n in 'Edx', 'Apps', 'Tweaks', 'Gaming', 'Config') { $t[$n] = $tabBody.Replace('{0}', $n) }
    return @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="RBI Window Debloat Kit" Width="1240" Height="840" MinWidth="960" MinHeight="620"
        WindowStartupLocation="CenterScreen" UseLayoutRounding="True"
        Background="{DynamicResource Bg}" Foreground="{DynamicResource Text}"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13">
  <Window.Resources>
$brushes
$styles
  </Window.Resources>
  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Border Background="{DynamicResource BgDeep}" BorderBrush="{DynamicResource Border}" BorderThickness="0,0,0,1" Padding="20,14">
      <DockPanel>
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
          <Border x:Name="UpdatePill" Style="{StaticResource Pill}" BorderBrush="{DynamicResource Highlight}" Visibility="Collapsed" Cursor="Hand"
                  ToolTip="A newer version is out. Click to open the release; run the launch command again to use it.">
            <TextBlock x:Name="UpdateText" Foreground="{DynamicResource Highlight}" FontSize="11" FontWeight="SemiBold"/>
          </Border>
          <Border x:Name="DryPill" Style="{StaticResource Pill}" BorderBrush="{DynamicResource Warning}" Visibility="Collapsed">
            <TextBlock Text="DRY RUN" Foreground="{DynamicResource Warning}" FontSize="11" FontWeight="SemiBold"/>
          </Border>
          <Border x:Name="AdminPill" Style="{StaticResource Pill}" BorderBrush="{DynamicResource Success}">
            <TextBlock x:Name="AdminText" Text="ADMINISTRATOR" Foreground="{DynamicResource Success}" FontSize="11" FontWeight="SemiBold"/>
          </Border>
          <ToggleButton x:Name="ThemeToggle" Style="{StaticResource Switch}" Content="Rose Dawn" Margin="20,0,0,0"
                        ToolTip="Switch between E_DX Rose (dark) and E_DX Rose Dawn (light)."/>
        </StackPanel>
        <StackPanel Orientation="Horizontal">
          <Border Width="40" Height="40" CornerRadius="11" Background="{DynamicResource Accent}" Margin="0,0,14,0">
            <TextBlock Text="E_" FontFamily="Cascadia Mono, Consolas" FontWeight="Bold" FontSize="17" Foreground="{DynamicResource OnAccent}"
                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <StackPanel VerticalAlignment="Center">
            <TextBlock FontSize="19" FontWeight="SemiBold"><Run Text="RBI" Foreground="{DynamicResource AccentText}"/><Run Text=" Window Debloat Kit" Foreground="{DynamicResource TextBright}"/></TextBlock>
            <TextBlock x:Name="Subtitle" Foreground="{DynamicResource Muted}" FontSize="12"/>
          </StackPanel>
        </StackPanel>
      </DockPanel>
    </Border>

    <Grid Grid.Row="1" Margin="20,14,20,4">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <Grid>
        <TextBox x:Name="SearchBox" Height="36" VerticalContentAlignment="Center" Padding="34,6,8,6"/>
        <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="{DynamicResource Faint}"
                   VerticalAlignment="Center" Margin="12,0,0,0" IsHitTestVisible="False"/>
        <TextBlock x:Name="SearchHint" Text="Search every app, tweak and tool...  (Ctrl+F)" Foreground="{DynamicResource Faint}"
                   VerticalAlignment="Center" Margin="36,0,0,0" IsHitTestVisible="False"/>
      </Grid>
      <StackPanel Grid.Column="1" Orientation="Horizontal" Margin="12,0,0,0">
        <Button x:Name="SelectAllBtn" Content="Select all" Margin="0,0,8,0" ToolTip="Tick everything shown on this tab."/>
        <Button x:Name="ClearBtn" Content="Clear" Margin="0,0,8,0" ToolTip="Untick everything on every tab."/>
        <Button x:Name="ImportBtn" Content="Import config" Margin="0,0,8,0" ToolTip="Load a JSON profile exported from this or another PC."/>
        <Button x:Name="ExportBtn" Content="Export config" Margin="0" ToolTip="Save your current selections as a JSON profile."/>
      </StackPanel>
    </Grid>

    <TabControl x:Name="Tabs" Grid.Row="2" Margin="20,6,20,0">
      <TabItem x:Name="TabEdx" Header="EDX &amp; RBI Suite">
$($t.Edx)
      </TabItem>
      <TabItem x:Name="TabApps" Header="Apps, Gaming &amp; FOSS">
$($t.Apps)
      </TabItem>
      <TabItem x:Name="TabTweaks" Header="Debloat &amp; Tweaks">
$($t.Tweaks)
      </TabItem>
      <TabItem x:Name="TabGaming" Header="Gaming &amp; VR Optimize">
$($t.Gaming)
      </TabItem>
      <TabItem x:Name="TabConfig" Header="Config &amp; Repairs">
$($t.Config)
      </TabItem>
      <TabItem x:Name="TabInfo" Header="System Info">
        <Grid Margin="0,14,0,0">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <WrapPanel Margin="0,0,0,6">
            <Button x:Name="InfoRefreshBtn" Content="Refresh" Style="{StaticResource PrimaryButton}"/>
            <Button x:Name="InfoCopyBtn" Content="Copy specs to clipboard"/>
          </WrapPanel>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <Border Style="{StaticResource Card}" HorizontalAlignment="Left" Padding="22,18">
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                <TextBlock x:Name="InfoLogo" FontFamily="Cascadia Mono, Consolas" FontSize="13" Foreground="{DynamicResource AccentText}"
                           Margin="0,0,28,0" VerticalAlignment="Top"/>
                <Grid x:Name="InfoGrid" Grid.Column="1" MinWidth="460">
                  <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                </Grid>
              </Grid>
            </Border>
          </ScrollViewer>
        </Grid>
      </TabItem>
    </TabControl>

    <Border Grid.Row="3" Background="{DynamicResource BgDeep}" BorderBrush="{DynamicResource Border}" BorderThickness="0,1,0,0" Padding="20,10">
      <Grid>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <DockPanel LastChildFill="True">
          <ToggleButton x:Name="DrawerToggle" DockPanel.Dock="Left" Style="{StaticResource Switch}" Content="Log" IsChecked="True" VerticalAlignment="Center"/>
          <CheckBox x:Name="DryRunBox" DockPanel.Dock="Left" Content="Dry run" Margin="20,0,0,0" VerticalAlignment="Center"
                    ToolTip="Show what would change, in the log, without changing anything."/>
          <Button x:Name="CancelBtn" DockPanel.Dock="Right" Content="Stop" Style="{StaticResource DangerButton}" Margin="12,0,0,0" IsEnabled="False"
                  ToolTip="Stop after the current item."/>
          <Button x:Name="CopyLogBtn" DockPanel.Dock="Right" Content="Copy log" Margin="12,0,0,0"
                  ToolTip="Copy this run's log to the clipboard, for an issue report."/>
          <Button x:Name="OpenFolderBtn" DockPanel.Dock="Right" Content="Logs &amp; backups" Margin="12,0,0,0"
                  ToolTip="%LOCALAPPDATA%\RBI-Debloat-Kit"/>
          <ProgressBar x:Name="Progress" DockPanel.Dock="Right" Width="220" Margin="12,0,0,0" VerticalAlignment="Center" Maximum="100"/>
          <TextBlock x:Name="StatusText" Margin="20,0,0,0" VerticalAlignment="Center" Foreground="{DynamicResource Muted}" Text="Ready." TextTrimming="CharacterEllipsis"/>
        </DockPanel>
        <TextBox x:Name="LogBox" Grid.Row="1" Height="170" Margin="0,10,0,0" IsReadOnly="True" Background="{DynamicResource Bg}"
                 FontFamily="Cascadia Mono, Consolas" FontSize="12" TextWrapping="NoWrap"
                 VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"/>
      </Grid>
    </Border>
  </Grid>
</Window>
"@
}

# ------------------------------------------------------------------ small builders

function New-RbiText {
    param([string]$Text, [string]$Brush = 'Text', [double]$Size = 0, [switch]$Bold, [switch]$Wrap)
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, $Brush)
    if ($Size -gt 0) { $tb.FontSize = $Size }
    if ($Bold) { $tb.FontWeight = [System.Windows.FontWeights]::SemiBold }
    if ($Wrap) { $tb.TextWrapping = 'Wrap' }
    return $tb
}

function New-RbiPill {
    param([string]$Text, [string]$Brush = 'AccentText')
    $b = New-Object System.Windows.Controls.Border
    $b.Style = $global:RbiUi.Window.FindResource('Pill')
    $b.SetResourceReference([System.Windows.Controls.Border]::BorderBrushProperty, $Brush)
    $t = New-RbiText $Text $Brush 10.5
    $b.Child = $t
    return $b
}

function New-RbiCard {
    param([string]$Title, [string]$Subtitle, [double]$Width = 352)
    $card = New-Object System.Windows.Controls.Border
    $card.Style = $global:RbiUi.Window.FindResource('Card')
    $card.Width = $Width
    $stack = New-Object System.Windows.Controls.StackPanel
    $h = New-RbiText $Title 'AccentText'
    $h.Style = $global:RbiUi.Window.FindResource('CardTitle')
    [void]$stack.Children.Add($h)
    if ($Subtitle) { $s = New-RbiText $Subtitle 'Faint' 11.5 -Wrap; $s.Margin = '0,-4,0,8'; [void]$stack.Children.Add($s) }
    $card.Child = $stack
    return @{ Border = $card; Stack = $stack; Items = New-Object System.Collections.ArrayList }
}

function New-RbiButton {
    param([string]$Text, [scriptblock]$OnClick, [string]$Style, [string]$ToolTip, [switch]$NoLock)
    $b = New-Object System.Windows.Controls.Button
    $b.Content = $Text
    if ($Style) { $b.Style = $global:RbiUi.Window.FindResource($Style) }
    if ($ToolTip) { $b.ToolTip = $ToolTip }
    $b.Add_Click($OnClick)
    if (-not $NoLock) { [void]$global:RbiUi.ActionButtons.Add($b) }
    return $b
}

function Add-RbiItem {
    # A checkbox with pills, registered for search, select-all and config import/export.
    param($Card, [string]$Kind, [string]$Key, [string]$Label, [string]$ToolTip, [string]$Tab, [string[]]$Pills = @(), [bool]$Foss = $false, [string]$Search = '')
    $cb = New-Object System.Windows.Controls.CheckBox
    $row = New-Object System.Windows.Controls.WrapPanel
    [void]$row.Children.Add((New-RbiText $Label 'Text'))
    foreach ($p in $Pills) {
        $parts = $p -split '\|', 2
        [void]$row.Children.Add((New-RbiPill $parts[0] $(if ($parts.Count -gt 1) { $parts[1] } else { 'AccentText' })))
    }
    $cb.Content = $row
    if ($ToolTip) { $cb.ToolTip = $ToolTip }
    [void]$Card.Stack.Children.Add($cb)
    $item = @{ Kind = $Kind; Key = $Key; Box = $cb; Card = $Card; Tab = $Tab; Foss = $Foss; Row = $row; Label = $Label
        Search = ($Label + ' ' + $Key + ' ' + $ToolTip + ' ' + $Search).ToLowerInvariant() }
    [void]$Card.Items.Add($item)
    [void]$global:RbiUi.Items.Add($item)
    return $item
}

# ------------------------------------------------------------------ background jobs

function Start-RbiUiJob {
    param([string]$Name, [scriptblock]$Script, [object[]]$Arguments = @(), [scriptblock]$OnDone)
    $ui = $global:RbiUi
    if ($global:RbiCtx.Busy) { [void][System.Windows.MessageBox]::Show('Something is still running. Wait for it to finish, or press Stop.', 'RBI Window Debloat Kit'); return }
    $global:RbiCtx.Busy = $true
    $global:RbiCtx.Cancel = $false
    foreach ($b in $ui.ActionButtons) { $b.IsEnabled = $false }
    $ui.CancelBtn.IsEnabled = $true
    $ui.Progress.Value = 0
    $ui.StatusText.Text = "$Name..."
    if (-not $ui.DrawerToggle.IsChecked) { $ui.DrawerToggle.IsChecked = $true }

    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    foreach ($f in Get-ChildItem Function: | Where-Object { $_.Name -like '*-Rbi*' }) {
        $iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry($f.Name, $f.Definition)))
    }
    $iss.Variables.Add((New-Object System.Management.Automation.Runspaces.SessionStateVariableEntry('RbiCtx', $global:RbiCtx, 'shared kit context')))
    $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace($iss)
    $rs.ApartmentState = 'STA'
    $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    $ps = [System.Management.Automation.PowerShell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Script.ToString())
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $ui.Job = @{ Name = $Name; PS = $ps; Runspace = $rs; OnDone = $OnDone; Handle = $ps.BeginInvoke() }
}

function Update-RbiUiTick {
    $ui = $global:RbiUi
    $ctx = $global:RbiCtx
    $msg = $null
    $sb = New-Object System.Text.StringBuilder
    $n = 0
    while ($n -lt 400 -and $ctx.Queue.TryDequeue([ref]$msg)) {
        $n++
        if ($msg.Type -eq 'log') { [void]$sb.AppendLine($msg.Text); if ($msg.Level -eq 'Step') { $ui.StatusText.Text = $msg.Text.Substring([Math]::Min(16, $msg.Text.Length)) } }
        elseif ($msg.Type -eq 'progress') { $ui.Progress.Value = [Math]::Max(0, [Math]::Min(100, $msg.Percent)); if ($msg.Text) { $ui.StatusText.Text = $msg.Text } }
    }
    if ($sb.Length -gt 0) {
        $ui.LogBox.AppendText($sb.ToString())
        if ($ui.LogBox.LineCount -gt 6000) { $ui.LogBox.Text = $ui.LogBox.Text.Substring([Math]::Max(0, $ui.LogBox.Text.Length - 300000)) }
        $ui.LogBox.ScrollToEnd()
    }
    $job = $ui.Job
    if ($job -and $job.Handle.IsCompleted) {
        $ui.Job = $null
        $result = $null
        try {
            $result = $job.PS.EndInvoke($job.Handle)
            foreach ($e in $job.PS.Streams.Error) { Write-RbiLog ([string]$e) Error }
        } catch { Write-RbiLog "$($job.Name) stopped: $($_.Exception.InnerException.Message)$($_.Exception.Message)" Error }
        finally { $job.PS.Dispose(); $job.Runspace.Dispose() }
        $ctx.Busy = $false
        foreach ($b in $ui.ActionButtons) { $b.IsEnabled = $true }
        $ui.CancelBtn.IsEnabled = $false
        $ui.StatusText.Text = "$($job.Name): finished."
        if ($job.OnDone) { try { & $job.OnDone $result } catch { Write-RbiLog "UI refresh: $($_.Exception.Message)" Warn } }
    }
}

# ------------------------------------------------------------------ selection helpers

function Get-RbiUiSelected {
    param([string]$Kind)
    return @($global:RbiUi.Items | Where-Object { $_.Kind -eq $Kind -and $_.Box.IsChecked } | ForEach-Object { $_.Key })
}

function Set-RbiUiSelected {
    param([string]$Kind, [string[]]$Keys, [switch]$Exclusive)
    foreach ($i in $global:RbiUi.Items) {
        if ($i.Kind -ne $Kind) { continue }
        if ($Keys -contains $i.Key) { $i.Box.IsChecked = $true } elseif ($Exclusive) { $i.Box.IsChecked = $false }
    }
}

function Update-RbiUiFilter {
    $ui = $global:RbiUi
    $q = $ui.SearchBox.Text.Trim().ToLowerInvariant()
    $ui.SearchHint.Visibility = $(if ($q) { 'Collapsed' } else { 'Visible' })
    $foss = [bool]$ui.FossOnly
    foreach ($i in $ui.Items) {
        $show = ((-not $q) -or $i.Search.Contains($q)) -and ((-not $foss) -or $i.Kind -ne 'app' -or $i.Foss)
        $i.Box.Visibility = $(if ($show) { 'Visible' } else { 'Collapsed' })
    }
    foreach ($c in $ui.Cards) {
        if ($c.Items.Count -eq 0) { continue }
        $any = @($c.Items | Where-Object { $_.Box.Visibility -eq 'Visible' }).Count -gt 0
        $c.Border.Visibility = $(if ($any) { 'Visible' } else { 'Collapsed' })
    }
}

function Update-RbiUiState {
    # Mark applied tweaks and installed EDX tools.
    $ui = $global:RbiUi
    $applied = Get-RbiAppliedTweakIds
    $installed = Get-RbiInstalledRecords
    $status = @{}
    try { $status = Get-RbiTweakStatusMap } catch { }
    foreach ($i in $ui.Items) {
        $mark = $null; $brush = 'Success'
        if ($i.Kind -eq 'tweak') {
            switch ($status[$i.Key]) {
                'applied' { $mark = 'applied' }
                'drifted' { $mark = 'reset by Windows'; $brush = 'Warning' }
                'active'  { $mark = 'already on'; $brush = 'Info' }
                'partial' { $mark = 'partly on'; $brush = 'Faint' }
            }
            if (-not $mark -and $applied -contains $i.Key) { $mark = 'applied' }
        }
        if ($i.Kind -eq 'edx' -and $installed.ContainsKey($i.Key)) { $mark = 'installed' }
        if ($i.Kind -eq 'app' -and $ui.InstalledApps -and ($ui.InstalledApps -contains $i.Key)) { $mark = 'installed' }
        if ($i.StateMark) { [void]$i.Row.Children.Remove($i.StateMark); $i.StateMark = $null }
        if ($mark) { $p = New-RbiPill $mark $brush; [void]$i.Row.Children.Add($p); $i.StateMark = $p }
    }
    if ($ui.UpdSecurity) {
        $ui.UpdSecurity.IsChecked = ($applied -contains 'updates-security')
        $ui.UpdDefault.IsChecked = -not ($applied -contains 'updates-security')
        $ui.UpdNoDrivers.IsChecked = ($applied -contains 'updates-nodrivers')
    }
}

function Confirm-Rbi {
    param([string]$Text)
    $r = [System.Windows.MessageBox]::Show($Text, 'RBI Window Debloat Kit', 'YesNo', 'Question')
    return ($r -eq 'Yes')
}

# ------------------------------------------------------------------ tabs

function Initialize-RbiEdxTab {
    $ui = $global:RbiUi
    $data = Get-RbiData 'edx-tools'
    $desktop = New-RbiCard 'Desktop apps' 'Installers and portable builds from each project''s latest GitHub release.'
    $cli = New-RbiCard 'Command-line tools' 'Commands go in %LOCALAPPDATA%\EDX-Tools\bin, added to your PATH.'
    foreach ($it in Get-RbiEdxItems) {
        $t = $it.Tool
        $site = Get-RbiProp $t 'site' ''
        $patterns = @($t.assets | Where-Object { $_.variant -eq $it.Variant } | ForEach-Object { $_.pattern }) -join ', '
        $tip = $t.description + "`n`ngithub.com/$($data.owner)/$($t.repo)" + $(if ($site) { "  |  $site" } else { '' })
        if ((Get-RbiProp $t 'installer') -and $it.Variant -eq 'cli') { $tip += "`nInstalls with the project's own installer script." }
        if ($patterns) { $tip += "`nRelease files: $patterns" }
        $pills = @()
        $rt = @($t.runtimes) + @($t.runtime) + @($t.assets | Where-Object { $_.variant -eq $it.Variant } | ForEach-Object { Get-RbiProp $_ 'runtime' })
        if ($rt -contains 'java21' -and $it.Variant -eq 'cli') { $pills += 'Java 21|Lilac' }
        if ($rt -contains 'python3') { $pills += 'Python|Lilac' }
        $card = if ($it.Group -eq 'cli') { $cli } else { $desktop }
        [void](Add-RbiItem $card 'edx' $it.Key $it.Label $tip 'TabEdx' $pills $true $t.repo)
    }
    $rt = New-RbiCard 'Runtimes' 'Installed for you, only when a tool needs them.'
    foreach ($line in @('Java 21 (Eclipse Temurin JRE): RBI Archive, RBIScript, RBI Crate CLI, jar builds',
                        'Python 3.12: EDX Days, Daily Baa and Terminal Arcade terminal versions, EDX Health',
                        'Visual C++ 2015-2022: RB-Files and RB-Term')) {
        $tb = New-RbiText $line 'Muted' 12 -Wrap; $tb.Margin = '0,2,0,4'; [void]$rt.Stack.Children.Add($tb)
    }
    foreach ($c in @($desktop, $cli, $rt)) { [void]$ui.Cards.Add($c); [void]$ui.EdxPanel.Children.Add($c.Border) }

    $install = {
        param($keys)
        Install-RbiEdxSelection -Keys $keys | Out-Null
    }
    $done = { Update-RbiUiState }
    foreach ($p in $data.presets) {
        $pid_ = $p.id
        $b = New-RbiButton $p.name ([scriptblock]::Create(@"
`$keys = Get-RbiEdxPresetKeys '$pid_'
Set-RbiUiSelected 'edx' `$keys -Exclusive
if (Confirm-Rbi ('Install ' + `$keys.Count + ' EDX / RBI items from github.com/Edx-X11 now?')) {
    Start-RbiUiJob -Name '$($p.name)' -Script `$global:RbiUi.EdxInstall -Arguments @(,`$keys) -OnDone `$global:RbiUi.RefreshState
}
"@)) $(if ($pid_ -eq 'full') { 'PrimaryButton' } else { $null }) 'Selects the matching tools and installs them.'
        [void]$ui.EdxActions.Children.Add($b)
    }
    $ui.EdxInstall = $install
    $ui.RefreshState = $done
    [void]$ui.EdxActions.Children.Add((New-RbiButton 'Install selected' {
                $k = Get-RbiUiSelected 'edx'
                if (-not $k.Count) { $global:RbiUi.StatusText.Text = 'Tick some tools first.'; return }
                Start-RbiUiJob -Name 'EDX tools' -Script $global:RbiUi.EdxInstall -Arguments @(, $k) -OnDone $global:RbiUi.RefreshState
            } 'PrimaryButton'))
    [void]$ui.EdxActions.Children.Add((New-RbiButton 'Update installed' {
                Start-RbiUiJob -Name 'Updating EDX tools' -Script { [void](Update-RbiEdxTools) } -OnDone $global:RbiUi.RefreshState
            } $null 'Checks each EDX tool this kit installed against its latest release and updates the ones that are behind.'))
    [void]$ui.EdxActions.Children.Add((New-RbiButton 'Remove selected' {
                $k = Get-RbiUiSelected 'edx'
                if (-not $k.Count) { return }
                Start-RbiUiJob -Name 'Remove EDX tools' -Script { param($keys) foreach ($x in $keys) { Remove-RbiEdxTool $x } } -Arguments @(, $k) -OnDone $global:RbiUi.RefreshState
            } $null 'Removes portable apps, jars and commands the kit installed. Tools installed by an .msi or setup are removed from Settings > Apps.'))
}

function Initialize-RbiAppsTab {
    $ui = $global:RbiUi
    $data = Get-RbiData 'apps'
    foreach ($c in $data.categories) {
        $card = New-RbiCard $c.name $null 300
        foreach ($a in @($data.apps | Where-Object { $_.category -eq $c.id })) {
            $pills = @(); if ($a.foss) { $pills += 'FOSS|Success' }
            [void](Add-RbiItem $card 'app' $a.id $a.name ($a.description + "`nwinget: " + $a.id) 'TabApps' $pills ([bool]$a.foss))
        }
        [void]$ui.Cards.Add($card); [void]$ui.AppsPanel.Children.Add($card.Border)
    }
    $sc = New-RbiCard 'Scoop (portable CLI tools)' 'Installs Scoop first if you tick any of these.' 300
    foreach ($s in $data.scoop) { [void](Add-RbiItem $sc 'scoop' $s.name $s.name ($s.description + "`nscoop install " + $s.name) 'TabApps' @('FOSS|Success') $true) }
    [void]$ui.Cards.Add($sc); [void]$ui.AppsPanel.Children.Add($sc.Border)

    foreach ($p in $data.presets) {
        $b = New-RbiButton $p.name ([scriptblock]::Create("Set-RbiUiSelected 'app' (Get-RbiAppPresetIds '$($p.id)'); `$global:RbiUi.StatusText.Text = 'Selected the $($p.name) apps.'")) $null 'Ticks this preset''s apps (adds to what''s already ticked).' -NoLock
        [void]$ui.AppsActions.Children.Add($b)
    }
    $fo = New-Object System.Windows.Controls.Primitives.ToggleButton
    $fo.Style = $ui.Window.FindResource('Switch')
    $fo.Content = 'FOSS only'
    $fo.Margin = '6,0,18,8'
    $fo.VerticalAlignment = 'Center'
    $fo.ToolTip = 'Show only free and open-source apps.'
    $fo.Add_Click({ $global:RbiUi.FossOnly = [bool]$this.IsChecked; Update-RbiUiFilter })
    [void]$ui.AppsActions.Children.Add($fo)
    [void]$ui.AppsActions.Children.Add((New-RbiButton 'Install selected' {
                $a = Get-RbiUiSelected 'app'; $s = Get-RbiUiSelected 'scoop'
                if (-not ($a.Count + $s.Count)) { $global:RbiUi.StatusText.Text = 'Tick some apps first.'; return }
                Start-RbiUiJob -Name 'Installing apps' -Script {
                    param($apps, $scoop)
                    if ($apps.Count) { [void](Install-RbiWingetApps -Ids $apps) }
                    if ($scoop.Count) { Install-RbiScoopApps -Names $scoop }
                    @(Get-RbiWingetInstalledIds)
                } -Arguments @($a, $s) -OnDone { param($r) if ($r -and $r.Count) { $global:RbiUi.InstalledApps = @($r); Update-RbiUiState } }
            } 'PrimaryButton'))
    [void]$ui.AppsActions.Children.Add((New-RbiButton 'Uninstall selected' {
                $a = Get-RbiUiSelected 'app'
                if (-not $a.Count) { return }
                if (-not (Confirm-Rbi "Uninstall $($a.Count) app(s) with winget?")) { return }
                Start-RbiUiJob -Name 'Uninstalling apps' -Script { param($ids) Uninstall-RbiWingetApps -Ids $ids } -Arguments @(, $a)
            } 'DangerButton'))
    [void]$ui.AppsActions.Children.Add((New-RbiButton 'Upgrade all apps' { Start-RbiUiJob -Name 'winget upgrade --all' -Script { Update-RbiAllApps } } $null 'winget upgrade --all: updates every app winget can see, not only ones from this kit.'))
    [void]$ui.AppsActions.Children.Add((New-RbiButton 'Install Scoop' { Start-RbiUiJob -Name 'Installing Scoop' -Script { [void](Install-RbiScoop) } } $null 'Scoop installs portable command-line tools into your user folder.'))
}

function Add-RbiTweakCards {
    param([string]$TabId, [string]$Tab, $Panel)
    $ui = $global:RbiUi
    $data = Get-RbiData 'tweaks'
    $win = Get-RbiWindowsInfo
    foreach ($c in @($data.categories | Where-Object { $_.tab -eq $TabId })) {
        $card = New-RbiCard $c.name $null
        foreach ($t in @($data.tweaks | Where-Object { $_.category -eq $c.id })) {
            $pills = @()
            $tip = $t.description
            $warn = Get-RbiProp $t 'warning'
            if ($warn) { $pills += 'careful|Warning'; $tip += "`n`nCareful: $warn" }
            if ((Get-RbiProp $t 'os') -eq '11') { $pills += 'Win 11|Info'; if (-not $win.IsWindows11) { $tip += "`n(Windows 11 only: skipped on this PC.)" } }
            if (Get-RbiProp $t 'reboot') { $pills += 'restart|Lilac' }
            $changes = @()
            foreach ($r in @(Get-RbiProp $t 'registry' @())) { if ($r) { $changes += ('{0}\{1} = {2}' -f ($r.path -replace ':', ''), $r.name, $r.value) } }
            foreach ($v in @(Get-RbiProp $t 'services' @())) { if ($v) { $changes += "Service $($v.name) -> $($v.startup)" } }
            foreach ($k in @(Get-RbiProp $t 'tasks' @())) { if ($k) { $changes += "Task off: $(($k -split '\\')[-1])" } }
            foreach ($a in @(Get-RbiProp $t 'appx' @())) { if ($a) { $changes += "Removes $($a.name)" } }
            $h = Get-RbiProp $t 'handler'
            if ($h) { $changes += @{ UltimatePower = 'powercfg: Ultimate Performance plan'; Hibernation = 'powercfg -h off'; UsbSuspend = 'powercfg: USB selective suspend 0'; OneDrive = 'OneDriveSetup /uninstall'; Nagle = 'TcpAckFrequency / TCPNoDelay per adapter' }[$h] }
            if ($changes.Count) {
                $shown = @($changes | Select-Object -First 8)
                $tip += "`n`nChanges:`n  " + ($shown -join "`n  ")
                if ($changes.Count -gt 8) { $tip += "`n  ...and $($changes.Count - 8) more" }
            }
            $pre = @($t.presets)
            if ($pre.Count) { $tip += "`n`nPresets: " + ($pre -join ', ') } else { $tip += "`n`nNot in any preset: tick it yourself." }
            [void](Add-RbiItem $card 'tweak' $t.id $t.name $tip $Tab $pills $false $c.name)
        }
        [void]$ui.Cards.Add($card); [void]$Panel.Children.Add($card.Border)
    }
}

function Add-RbiTweakActions {
    param($Panel, [string[]]$Presets)
    $ui = $global:RbiUi
    $names = @{ standard = 'Standard (recommended)'; minimal = 'Minimal (safe)'; gaming = 'Gaming'; vr = 'Gaming & VR' }
    foreach ($p in $Presets) {
        $label = '{0}  ({1})' -f $names[$p], @(Get-RbiPresetTweakIds $p).Count
        $b = New-RbiButton $label ([scriptblock]::Create("Set-RbiUiSelected 'tweak' (Get-RbiPresetTweakIds '$p') -Exclusive; `$global:RbiUi.StatusText.Text = 'Selected the $($names[$p]) preset on both tweak tabs. Press Apply selected.'")) $null 'Ticks this preset''s tweaks on the Debloat and Gaming tabs. Nothing changes until you press Apply selected.' -NoLock
        [void]$Panel.Children.Add($b)
    }
    [void]$Panel.Children.Add((New-RbiButton 'Apply selected' {
                $ids = Get-RbiUiSelected 'tweak'
                if (-not $ids.Count) { $global:RbiUi.StatusText.Text = 'Tick some tweaks first.'; return }
                if (-not $global:RbiCtx.DryRun) {
                    $ts = @($ids | ForEach-Object { Get-RbiTweak $_ })
                    $apps = @($ts | Where-Object { (Get-RbiProp $_ 'appx') -or (Get-RbiProp $_ 'handler') -eq 'OneDrive' }).Count
                    $boot = @($ts | Where-Object { Get-RbiProp $_ 'reboot' }).Count
                    $warn = @($ts | Where-Object { Get-RbiProp $_ 'warning' } | ForEach-Object { $_.name })
                    $msg = "Apply $($ids.Count) tweak(s)?"
                    if ($apps) { $msg += "`n`n$apps remove preinstalled apps." }
                    if ($boot) { $msg += "`n$boot need a restart to take effect." }
                    if ($warn.Count) { $msg += "`n`nCareful with: " + ($warn -join '; ') + '.' }
                    $msg += "`n`nEverything is backed up first and can be undone."
                    if (-not (Confirm-Rbi $msg)) { return }
                }
                $rp = [bool]$global:RbiUi.RestoreBox.IsChecked
                Start-RbiUiJob -Name "Applying $($ids.Count) tweak(s)" -Script { param($ids, $rp) [void](Invoke-RbiTweaks -Ids $ids -NoRestorePoint:(-not $rp)) } -Arguments @($ids, $rp) -OnDone $global:RbiUi.RefreshState
            } 'PrimaryButton' 'Applies every ticked tweak on the Debloat and Gaming tabs. Originals are backed up first.'))
    [void]$Panel.Children.Add((New-RbiButton 'Re-apply reset' {
                $ids = Get-RbiDriftedTweakIds
                if (-not $ids.Count) { $global:RbiUi.StatusText.Text = 'Nothing to re-apply: every applied tweak is still in place.'; return }
                if (-not (Confirm-Rbi "Windows reset $($ids.Count) tweak(s) you applied. Apply them again?")) { return }
                Start-RbiUiJob -Name 'Re-applying reset tweaks' -Script { param($ids) [void](Invoke-RbiTweaks -Ids $ids -NoRestorePoint) } -Arguments @(, $ids) -OnDone $global:RbiUi.RefreshState
            } $null 'Big Windows updates sometimes put settings back. This applies again any tweak marked "reset by Windows".'))
    [void]$Panel.Children.Add((New-RbiButton 'Undo selected' {
                $ids = Get-RbiUiSelected 'tweak'
                if (-not $ids.Count) { return }
                Start-RbiUiJob -Name 'Undoing tweaks' -Script { param($ids) [void](Invoke-RbiTweaks -Ids $ids -Undo -NoRestorePoint) } -Arguments @(, $ids) -OnDone $global:RbiUi.RefreshState
            } $null 'Puts the ticked tweaks back the way they were before this kit changed them.'))
    [void]$Panel.Children.Add((New-RbiButton 'Undo all' {
                $n = (Get-RbiAppliedTweakIds).Count
                if ($n -eq 0) { $global:RbiUi.StatusText.Text = 'Nothing to undo.'; return }
                if (-not (Confirm-Rbi "Undo all $n tweak(s) this kit applied?")) { return }
                Start-RbiUiJob -Name 'Undo all' -Script { [void](Undo-RbiAllTweaks -NoRestorePoint) } -OnDone $global:RbiUi.RefreshState
            } 'DangerButton' 'Undoes every tweak recorded in backups\state.json.'))
}

function Initialize-RbiTweakTabs {
    $ui = $global:RbiUi
    Add-RbiTweakActions $ui.TweaksActions @('standard', 'minimal', 'vr')
    $rb = New-Object System.Windows.Controls.CheckBox
    $rb.Content = 'Restore point first'
    $rb.IsChecked = $true
    $rb.Margin = '8,6,0,8'
    $rb.ToolTip = 'Create a System Restore point before applying (recommended).'
    $ui.RestoreBox = $rb
    [void]$ui.TweaksActions.Children.Add($rb)
    Add-RbiTweakCards 'tweaks' 'TabTweaks' $ui.TweaksPanel
    Add-RbiTweakActions $ui.GamingActions @('gaming', 'vr')
    Add-RbiTweakCards 'gaming' 'TabGaming' $ui.GamingPanel
}

function Initialize-RbiConfigTab {
    $ui = $global:RbiUi
    $fc = New-RbiCard 'Windows features' 'Turning a feature on or off usually needs a restart.' 400
    foreach ($f in Get-RbiFeatures) {
        $dp = New-Object System.Windows.Controls.DockPanel
        $dp.Margin = '0,2,0,2'
        $fid = $f.Id
        $on = New-RbiButton 'On' ([scriptblock]::Create("Start-RbiUiJob -Name 'Turning on $($f.Name)' -Script { param(`$i) Set-RbiFeature `$i } -Arguments @('$fid')")) $null $f.Description
        $off = New-RbiButton 'Off' ([scriptblock]::Create("Start-RbiUiJob -Name 'Turning off $($f.Name)' -Script { param(`$i) Set-RbiFeature `$i -Disable } -Arguments @('$fid')")) $null "Turn $($f.Name) off."
        foreach ($b in @($off, $on)) { $b.Padding = '10,4'; $b.Margin = '6,0,0,4'; [System.Windows.Controls.DockPanel]::SetDock($b, 'Right'); [void]$dp.Children.Add($b) }
        $lbl = New-RbiText $f.Name 'Text'; $lbl.VerticalAlignment = 'Center'; $lbl.ToolTip = $f.Description
        [void]$dp.Children.Add($lbl)
        [void]$fc.Stack.Children.Add($dp)
    }
    $uc = New-RbiCard 'Windows Update' 'Choose how Windows Update behaves, then Apply.' 360
    $r1 = New-Object System.Windows.Controls.RadioButton; $r1.Content = 'Default (Windows decides)'; $r1.GroupName = 'upd'; $r1.IsChecked = $true
    $r1.ToolTip = 'Removes the policies this kit set.'
    $r2 = New-Object System.Windows.Controls.RadioButton; $r2.Content = 'Security updates only (defer features 365 days)'; $r2.GroupName = 'upd'
    $r2.ToolTip = (Get-RbiTweak 'updates-security').description
    $c3 = New-Object System.Windows.Controls.CheckBox; $c3.Content = 'No driver updates through Windows Update'; $c3.Margin = '0,10,0,10'
    $c3.ToolTip = (Get-RbiTweak 'updates-nodrivers').description
    foreach ($x in @($r1, $r2, $c3)) { [void]$uc.Stack.Children.Add($x) }
    $ui.UpdDefault = $r1; $ui.UpdSecurity = $r2; $ui.UpdNoDrivers = $c3
    [void]$uc.Stack.Children.Add((New-RbiButton 'Apply update policy' {
                $mode = if ($global:RbiUi.UpdSecurity.IsChecked) { 'security' } else { 'default' }
                $nd = [bool]$global:RbiUi.UpdNoDrivers.IsChecked
                Start-RbiUiJob -Name 'Windows Update policy' -Script { param($m, $d) Set-RbiUpdatePolicy -Mode $m -NoDrivers $d } -Arguments @($mode, $nd) -OnDone $global:RbiUi.RefreshState
            } 'PrimaryButton'))
    $rc = New-RbiCard 'Repairs' 'Each one logs its output below.' 380
    foreach ($r in Get-RbiRepairs) {
        $b = New-RbiButton $r.Name ([scriptblock]::Create("Start-RbiUiJob -Name '$($r.Name)' -Script { param(`$i) Invoke-RbiRepair `$i } -Arguments @('$($r.Id)')")) $null $r.Description
        $b.HorizontalContentAlignment = 'Left'; $b.Margin = '0,0,0,6'
        [void]$rc.Stack.Children.Add($b)
    }
    foreach ($c in @($fc, $uc, $rc)) { [void]$ui.Cards.Add($c); [void]$ui.ConfigPanel.Children.Add($c.Border) }
}

function Show-RbiSystemInfo {
    param($Info)
    $ui = $global:RbiUi
    $ui.SystemInfo = $Info
    $g = $ui.InfoGrid
    $g.Children.Clear(); $g.RowDefinitions.Clear()
    $row = 0
    foreach ($k in $Info.Keys) {
        [void]$g.RowDefinitions.Add((New-Object System.Windows.Controls.RowDefinition))
        $a = New-RbiText $k 'AccentText' -Bold; $a.Margin = '0,3,18,3'
        $b = New-RbiText ([string]$Info[$k]) 'Text' -Wrap; $b.Margin = '0,3,0,3'
        [System.Windows.Controls.Grid]::SetRow($a, $row); [System.Windows.Controls.Grid]::SetRow($b, $row)
        [System.Windows.Controls.Grid]::SetColumn($b, 1)
        [void]$g.Children.Add($a); [void]$g.Children.Add($b)
        $row++
    }
}

function Initialize-RbiInfoTab {
    $ui = $global:RbiUi
    $ui.InfoLogo.Text = @(
        '  ########   ',
        '  ##         ',
        '  ##         ',
        '  #######    ',
        '  ##         ',
        '  ##         ',
        '  ########   ',
        '              ',
        '  ########## ',
        '',
        '  E_DX Rose  '
    ) -join "`n"
    $refresh = {
        Start-RbiUiJob -Name 'Reading system info' -Script { @{ Info = Get-RbiSystemInfo; Latest = Get-RbiLatestVersion; Apps = @(Get-RbiWingetInstalledIds) } } -OnDone {
            param($r)
            if (-not $r -or -not $r.Count) { return }
            $res = $r[0]
            if ($res.Info) { Show-RbiSystemInfo $res.Info }
            if ($res.Apps) { $global:RbiUi.InstalledApps = @($res.Apps); Update-RbiUiState }
            if ($res.Latest -and (Test-RbiNewerVersion $res.Latest $global:RbiCtx.Version)) {
                $global:RbiUi.UpdateText.Text = "v$($res.Latest) AVAILABLE"
                $global:RbiUi.UpdatePill.Visibility = 'Visible'
            }
        }
    }
    $ui.InfoRefresh = $refresh
    $ui.InfoRefreshBtn.Add_Click($refresh)
    $ui.InfoCopyBtn.Add_Click({
            if ($global:RbiUi.SystemInfo) { [System.Windows.Clipboard]::SetText((Format-RbiSystemInfo $global:RbiUi.SystemInfo)); $global:RbiUi.StatusText.Text = 'Specs copied to the clipboard.' }
        })
    [void]$ui.ActionButtons.Add($ui.InfoRefreshBtn)
}

# ------------------------------------------------------------------ window

function New-RbiMainWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    [xml]$xaml = Get-RbiMainXaml
    $reader = New-Object System.Xml.XmlNodeReader $xaml
    $window = [Windows.Markup.XamlReader]::Load($reader)
    $ui = @{ Window = $window; Items = New-Object System.Collections.ArrayList; Cards = New-Object System.Collections.ArrayList
        ActionButtons = New-Object System.Collections.ArrayList; FossOnly = $false; Job = $null }
    $xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
        $n = $_.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
        if ($n) { $ui[$n] = $window.FindName($n) }
    }
    $global:RbiUi = $ui

    $w = Get-RbiWindowsInfo
    $ui.Subtitle.Text = "v$($global:RbiCtx.Version)  -  $($w.Name) $($w.DisplayVersion) (build $($w.Build))  -  debloat, tweaks and installers with full undo"
    if (-not (Test-RbiAdmin)) { $ui.AdminText.Text = 'NOT ADMIN'; $ui.AdminPill.SetResourceReference([System.Windows.Controls.Border]::BorderBrushProperty, 'Danger'); $ui.AdminText.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'Danger') }

    Initialize-RbiEdxTab
    Initialize-RbiAppsTab
    Initialize-RbiTweakTabs
    Initialize-RbiConfigTab
    Initialize-RbiInfoTab
    Update-RbiUiState
    Update-RbiUiFilter

    # header and toolbar
    $theme = (Get-RbiSettings)['theme']
    if ($theme -eq 'dawn') { $ui.ThemeToggle.IsChecked = $true; Set-RbiTheme $window 'dawn' }
    $ui.ThemeToggle.Add_Click({
            $n = if ($this.IsChecked) { 'dawn' } else { 'rose' }
            Set-RbiTheme $global:RbiUi.Window $n
            Set-RbiSetting 'theme' $n
        })
    $ui.SearchBox.Add_TextChanged({ Update-RbiUiFilter })
    $ui.SelectAllBtn.Add_Click({
            $tab = $global:RbiUi.Tabs.SelectedItem.Name
            foreach ($i in $global:RbiUi.Items) { if ($i.Tab -eq $tab -and $i.Box.Visibility -eq 'Visible') { $i.Box.IsChecked = $true } }
        })
    $ui.ClearBtn.Add_Click({ foreach ($i in $global:RbiUi.Items) { $i.Box.IsChecked = $false } })
    $ui.ExportBtn.Add_Click({
            $d = New-Object Microsoft.Win32.SaveFileDialog
            $d.Filter = 'RBI config (*.json)|*.json'; $d.FileName = "rbi-debloat-$env:COMPUTERNAME.json"
            if ($d.ShowDialog()) {
                Export-RbiConfig -Path $d.FileName -Tweaks (Get-RbiUiSelected 'tweak') -Apps (Get-RbiUiSelected 'app') -Edx (Get-RbiUiSelected 'edx') -Scoop (Get-RbiUiSelected 'scoop') -Theme $(if ($global:RbiUi.ThemeToggle.IsChecked) { 'dawn' } else { 'rose' })
            }
        })
    $ui.ImportBtn.Add_Click({
            $d = New-Object Microsoft.Win32.OpenFileDialog
            $d.Filter = 'RBI config (*.json)|*.json|All files|*.*'
            if ($d.ShowDialog()) {
                try {
                    $c = Read-RbiConfig $d.FileName
                    Set-RbiUiSelected 'tweak' $c.tweaks -Exclusive; Set-RbiUiSelected 'app' $c.apps -Exclusive
                    Set-RbiUiSelected 'edx' $c.edx -Exclusive; Set-RbiUiSelected 'scoop' $c.scoop -Exclusive
                    if ($c.theme -eq 'dawn' -or $c.theme -eq 'rose') { $global:RbiUi.ThemeToggle.IsChecked = ($c.theme -eq 'dawn'); Set-RbiTheme $global:RbiUi.Window $c.theme }
                    $global:RbiUi.StatusText.Text = "Loaded $($d.SafeFileName): $($c.tweaks.Count) tweaks, $($c.apps.Count) apps, $($c.edx.Count) EDX items. Review, then Apply / Install."
                } catch { [void][System.Windows.MessageBox]::Show("That file isn't an RBI config: $($_.Exception.Message)", 'RBI Window Debloat Kit') }
            }
        })

    # drawer
    $ui.DrawerToggle.Add_Click({ $global:RbiUi.LogBox.Visibility = $(if ($this.IsChecked) { 'Visible' } else { 'Collapsed' }) })
    $ui.DryRunBox.Add_Click({
            $global:RbiCtx.DryRun = [bool]$this.IsChecked
            $global:RbiUi.DryPill.Visibility = $(if ($this.IsChecked) { 'Visible' } else { 'Collapsed' })
        })
    if ($global:RbiCtx.DryRun) { $ui.DryRunBox.IsChecked = $true; $ui.DryPill.Visibility = 'Visible' }
    $ui.CancelBtn.Add_Click({ $global:RbiCtx.Cancel = $true; $global:RbiUi.StatusText.Text = 'Stopping after the current item...' })
    $ui.OpenFolderBtn.Add_Click({ Start-Process explorer.exe $global:RbiCtx.Root })
    $ui.CopyLogBtn.Add_Click({
            $t = $global:RbiUi.LogBox.Text
            if ($t) { [System.Windows.Clipboard]::SetText($t); $global:RbiUi.StatusText.Text = 'Log copied to the clipboard.' }
        })

    $ui.UpdatePill.Add_MouseLeftButtonUp({ Start-Process 'https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest' })
    # Ctrl+F jumps to search, Esc clears it
    $window.Add_PreviewKeyDown({
            param($s, $e)
            $ctrl = ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control) -ne 0
            if ($ctrl -and $e.Key -eq 'F') { $global:RbiUi.SearchBox.Focus() | Out-Null; $global:RbiUi.SearchBox.SelectAll(); $e.Handled = $true }
            elseif ($e.Key -eq 'Escape' -and $global:RbiUi.SearchBox.Text) { $global:RbiUi.SearchBox.Text = ''; $e.Handled = $true }
        })

    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(120)
    $timer.Add_Tick({ Update-RbiUiTick })
    $ui.Timer = $timer
    $window.Add_Closing({
            param($s, $e)
            if ($global:RbiCtx.Busy -and -not (Confirm-Rbi 'A job is still running. Close anyway? It will be stopped part-way.')) { $e.Cancel = $true; return }
            $global:RbiUi.Timer.Stop()
            if ($global:RbiUi.Job) { try { $global:RbiUi.Job.PS.Stop() } catch { } }
        })
    $window.Add_ContentRendered({ & $global:RbiUi.InfoRefresh })
    return $ui
}

function Show-RbiMainWindow {
    $ui = New-RbiMainWindow
    Write-RbiLog "RBI Window Debloat Kit $($global:RbiCtx.Version). Log: $($global:RbiCtx.LogFile)" Ok
    $ui.Timer.Start()
    [void]$ui.Window.ShowDialog()
}

function Test-RbiUi {
    # --selftest: builds the whole window without showing it and checks every part exists.
    $ui = New-RbiMainWindow
    $need = 'Tabs', 'SearchBox', 'LogBox', 'Progress', 'ThemeToggle', 'EdxPanel', 'AppsPanel', 'TweaksPanel', 'GamingPanel', 'ConfigPanel', 'InfoGrid', 'DrawerToggle', 'DryRunBox', 'CancelBtn', 'CopyLogBtn', 'UpdatePill'
    $missing = @($need | Where-Object { -not $ui[$_] })
    if ($missing.Count) { throw "UI is missing: $($missing -join ', ')" }
    $counts = @{}
    foreach ($i in $ui.Items) { $counts[$i.Kind] = 1 + [int]$counts[$i.Kind] }
    foreach ($k in 'tweak', 'app', 'edx', 'scoop') { if (-not $counts[$k]) { throw "UI has no $k items" } }
    Set-RbiTheme $ui.Window 'dawn'; Set-RbiTheme $ui.Window 'rose'
    $ui.SearchBox.Text = 'steam'; Update-RbiUiFilter
    $visible = @($ui.Items | Where-Object { $_.Box.Visibility -eq 'Visible' }).Count
    if ($visible -lt 1) { throw 'search for "steam" found nothing' }
    $ui.SearchBox.Text = ''; Update-RbiUiFilter
    Set-RbiUiSelected 'tweak' (Get-RbiPresetTweakIds 'vr') -Exclusive
    $sel = (Get-RbiUiSelected 'tweak').Count
    # Run a real background job the way every button does: functions copied into a runspace, log lines and the
    # result coming back through the queue and OnDone.
    $global:RbiSelfTestResult = $null
    Start-RbiUiJob -Name 'Self-test job' -Script {
        Write-RbiLog 'self-test job running' Ok
        Set-RbiProgress 50 'halfway'
        @{ Tweaks = @(Get-RbiTweaks).Count; Status = (Get-RbiTweakStatusMap).Count; Admin = (Test-RbiAdmin) }
    } -OnDone { param($r) $global:RbiSelfTestResult = $r[0] }
    $deadline = (Get-Date).AddSeconds(90)
    while ($global:RbiCtx.Busy -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 100; Update-RbiUiTick }
    if ($global:RbiCtx.Busy) { throw 'the background job did not finish within 90 seconds' }
    $jr = $global:RbiSelfTestResult
    if (-not $jr -or $jr.Tweaks -lt 1 -or $jr.Status -ne $jr.Tweaks) { throw "the background job returned the wrong result ($($jr | Out-String))" }
    if ($ui.LogBox.Text -notmatch 'self-test job running') { throw 'log lines from the background job did not reach the log box' }
    foreach ($b in $ui.ActionButtons) { if (-not $b.IsEnabled) { throw 'buttons stayed disabled after the job finished' } }
    Update-RbiUiState
    $marks = @($ui.Items | Where-Object { $_.StateMark }).Count
    Write-RbiLog "Background job round trip OK ($($jr.Tweaks) tweaks checked in the runspace; $marks items show a status)." Ok
    if (-not (Test-RbiNewerVersion '9.9.9' '1.0.0') -or (Test-RbiNewerVersion '1.0.0' '1.0.0') -or (Test-RbiNewerVersion 'x' '1.0.0')) { throw 'Test-RbiNewerVersion is wrong' }
    Write-RbiLog ("UI self-test passed: {0} tweaks, {1} apps, {2} EDX items, {3} Scoop tools, {4} cards; VR preset ticks {5}." -f $counts['tweak'], $counts['app'], $counts['edx'], $counts['scoop'], $ui.Cards.Count, $sel) Ok
    $ui.Window.Close()
}

function Save-RbiScreenshots {
    # --screenshot DIR: renders the real window (Debloat tab, Standard preset ticked) in both themes to PNG, without showing it.
    param([string]$Directory)
    if (-not (Test-Path $Directory)) { New-Item -ItemType Directory -Force -Path $Directory | Out-Null }
    $ui = New-RbiMainWindow
    $ui.Tabs.SelectedIndex = 2
    Set-RbiUiSelected 'tweak' (Get-RbiPresetTweakIds 'standard') -Exclusive
    # fixed text (no clock) so the images only change when the window does
    $ui.LogBox.Text = "RBI Window Debloat Kit $($global:RbiCtx.Version)`r`nStandard preset selected on the Debloat and Gaming tabs: press Apply selected to apply it.`r`nA restore point and a backup of every value come first; Undo all puts everything back."
    $ui.StatusText.Text = 'Ready.'
    $root = $ui.Window.Content
    $root.SetResourceReference([System.Windows.Controls.Panel]::BackgroundProperty, 'Bg')
    $w = 1240; $h = 840
    foreach ($theme in 'rose', 'dawn') {
        Set-RbiTheme $ui.Window $theme
        $root.Measure((New-Object System.Windows.Size($w, $h)))
        $root.Arrange((New-Object System.Windows.Rect(0, 0, $w, $h)))
        $root.UpdateLayout()
        $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($root)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $file = Join-Path $Directory "screenshot-$theme.png"
        $fs = [IO.File]::Create($file)
        try { $enc.Save($fs) } finally { $fs.Close() }
        Write-RbiLog "Saved $file" Ok
    }
    $ui.Window.Close()
}
