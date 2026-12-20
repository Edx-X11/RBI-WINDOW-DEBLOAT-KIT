# RBI Window Debloat Kit - E_DX Rose (dark) and E_DX Rose Dawn (light) for WPF.
# Colours are E_DX Rose 1.0.x's palette.json (github.com/Edx-X11/E_DX-Rose), so the kit matches every other port.

function Get-RbiThemePalette {
    param([ValidateSet('rose', 'dawn')][string]$Name = 'rose')
    if ($Name -eq 'dawn') {
        return [ordered]@{
            BgDeep = '#efe2e5'; Bg = '#fbf4f5'; Panel = '#f5e9ec'; Raised = '#ecd9de'; Border = '#dcc0c7'
            Faint = '#725a68'; Muted = '#5c4452'; Text = '#3a2430'; TextBright = '#22121a'
            Accent = '#933f53'; AccentText = '#9e475c'; Highlight = '#8a3449'; OnAccent = '#fbf4f5'
            Success = '#26704a'; Warning = '#8d520d'; Danger = '#ae3249'; Info = '#24706e'; Lilac = '#7350b8'
        }
    }
    return [ordered]@{
        BgDeep = '#0f080c'; Bg = '#160c12'; Panel = '#24131b'; Raised = '#331a26'; Border = '#4a2735'
        Faint = '#9e8c99'; Muted = '#b9a0a7'; Text = '#f1dfe3'; TextBright = '#fff4f6'
        Accent = '#c46b78'; AccentText = '#e7a3ad'; Highlight = '#f3c1c9'; OnAccent = '#fff4f6'
        Success = '#8fd6a5'; Warning = '#f0a359'; Danger = '#ec7a98'; Info = '#78c2c0'; Lilac = '#b9a0f0'
    }
}

function Get-RbiThemeBrushXaml {
    param([string]$Name = 'rose')
    $p = Get-RbiThemePalette $Name
    $sb = New-Object System.Text.StringBuilder
    foreach ($k in $p.Keys) { [void]$sb.AppendLine(('    <SolidColorBrush x:Key="{0}" Color="{1}"/>' -f $k, $p[$k])) }
    return $sb.ToString()
}

function Get-RbiThemeStyleXaml {
    # Control styles. Every colour is a DynamicResource, so Set-RbiTheme can swap palettes live.
    return @'
    <Style TargetType="ToolTip">
      <Setter Property="Background" Value="{DynamicResource Panel}"/>
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Border}"/>
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="MaxWidth" Value="420"/>
      <Setter Property="ContentTemplate">
        <Setter.Value>
          <DataTemplate><TextBlock Text="{Binding}" TextWrapping="Wrap"/></DataTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BaseButton" TargetType="Button">
      <Setter Property="Background" Value="{DynamicResource Raised}"/>
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Border}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource AccentText}"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="Bd" Property="Opacity" Value="0.8"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="Bd" Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource BaseButton}"/>
    <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Background" Value="{DynamicResource Accent}"/>
      <Setter Property="Foreground" Value="{DynamicResource OnAccent}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Accent}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="DangerButton" TargetType="Button" BasedOn="{StaticResource BaseButton}">
      <Setter Property="Foreground" Value="{DynamicResource Danger}"/>
    </Style>

    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="Margin" Value="0,3,0,3"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="Box" Width="17" Height="17" CornerRadius="4" BorderThickness="1.5" VerticalAlignment="Top" Margin="0,1,9,0"
                      BorderBrush="{DynamicResource Border}" Background="{DynamicResource Bg}">
                <Path x:Name="Mark" Data="M3,8.5 L6.5,12 L13,4.5" Stroke="{DynamicResource OnAccent}" StrokeThickness="2"
                      Visibility="Collapsed" Margin="0,-1,0,0"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Box" Property="Background" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Box" Property="BorderBrush" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Box" Property="BorderBrush" Value="{DynamicResource AccentText}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="Margin" Value="0,3,0,3"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="Ring" Width="17" Height="17" CornerRadius="9" BorderThickness="1.5" Margin="0,1,9,0" VerticalAlignment="Top"
                      BorderBrush="{DynamicResource Border}" Background="{DynamicResource Bg}">
                <Ellipse x:Name="Dot" Width="7" Height="7" Fill="{DynamicResource OnAccent}" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Ring" Property="Background" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Ring" Property="BorderBrush" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Dot" Property="Visibility" Value="Visible"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Switch" TargetType="ToggleButton">
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToggleButton">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="Track" Width="38" Height="20" CornerRadius="10" Background="{DynamicResource Raised}"
                      BorderBrush="{DynamicResource Border}" BorderThickness="1">
                <Ellipse x:Name="Knob" Width="14" Height="14" Fill="{DynamicResource Muted}" HorizontalAlignment="Left" Margin="3,0,0,0"/>
              </Border>
              <ContentPresenter Margin="9,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Track" Property="BorderBrush" Value="{DynamicResource Accent}"/>
                <Setter TargetName="Knob" Property="Fill" Value="{DynamicResource OnAccent}"/>
                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="Knob" Property="Margin" Value="0,0,3,0"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource Panel}"/>
      <Setter Property="Foreground" Value="{DynamicResource Text}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Border}"/>
      <Setter Property="CaretBrush" Value="{DynamicResource AccentText}"/>
      <Setter Property="SelectionBrush" Value="{DynamicResource Accent}"/>
      <Setter Property="Padding" Value="8,6"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource AccentText}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="TabControl">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Padding" Value="0"/>
    </Style>
    <Style TargetType="TabItem">
      <Setter Property="Foreground" Value="{DynamicResource Muted}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TabItem">
            <Border x:Name="Bd" Padding="14,9" Margin="0,0,4,0" CornerRadius="8,8,0,0" Background="Transparent" BorderThickness="0,0,0,2" BorderBrush="Transparent">
              <ContentPresenter ContentSource="Header" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="{DynamicResource Panel}"/>
                <Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource AccentText}"/>
                <Setter Property="Foreground" Value="{DynamicResource TextBright}"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="{DynamicResource Text}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ProgressBar">
      <Setter Property="Foreground" Value="{DynamicResource AccentText}"/>
      <Setter Property="Background" Value="{DynamicResource Raised}"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Height" Value="6"/>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Width" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate TargetType="Thumb">
                      <Border Background="{DynamicResource Border}" CornerRadius="5" Margin="2"/>
                    </ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="Height" Value="10"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Track x:Name="PART_Track" IsDirectionReversed="False">
                  <Track.Thumb>
                    <Thumb>
                      <Thumb.Template>
                        <ControlTemplate TargetType="Thumb">
                          <Border Background="{DynamicResource Border}" CornerRadius="5" Margin="2"/>
                        </ControlTemplate>
                      </Thumb.Template>
                    </Thumb>
                  </Track.Thumb>
                </Track>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{DynamicResource Panel}"/>
      <Setter Property="BorderBrush" Value="{DynamicResource Border}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="Padding" Value="14,12"/>
      <Setter Property="Margin" Value="0,0,12,12"/>
    </Style>
    <Style x:Key="CardTitle" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{DynamicResource AccentText}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Margin" Value="0,0,0,8"/>
    </Style>
    <Style x:Key="Pill" TargetType="Border">
      <Setter Property="CornerRadius" Value="6"/>
      <Setter Property="Padding" Value="5,0"/>
      <Setter Property="Margin" Value="6,0,0,0"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="BorderThickness" Value="1"/>
    </Style>
'@
}

function Set-RbiTheme {
    # Swap every brush in place; DynamicResource bindings repaint at once.
    param($Window, [ValidateSet('rose', 'dawn')][string]$Name)
    $p = Get-RbiThemePalette $Name
    foreach ($k in $p.Keys) {
        $brush = ([System.Windows.Media.BrushConverter]::new()).ConvertFromString($p[$k])
        $brush.Freeze()
        if ($Window.Resources.Contains($k)) { $Window.Resources.Remove($k) }
        $Window.Resources.Add($k, $brush.PSObject.BaseObject)
    }
}

function Get-RbiWindowsTerminalSchemes {
    # Windows Terminal schemes from ports/terminals/windows-terminal in E_DX Rose.
    $rose = [ordered]@{
        name = 'E_DX Rose'; background = '#160c12'; foreground = '#f1dfe3'; cursorColor = '#e7a3ad'; selectionBackground = '#4a2735'
        black = '#24131b'; red = '#ec7a98'; green = '#8fd6a5'; yellow = '#f0a359'; blue = '#6694d9'; purple = '#e7a3ad'; cyan = '#78c2c0'; white = '#f1dfe3'
        brightBlack = '#8a7682'; brightRed = '#f59ab2'; brightGreen = '#a9e4bb'; brightYellow = '#f5c07f'; brightBlue = '#8cb0e8'; brightPurple = '#f3c1c9'; brightCyan = '#9ad9d6'; brightWhite = '#fff4f6'
    }
    $dawn = [ordered]@{
        name = 'E_DX Rose Dawn'; background = '#fbf4f5'; foreground = '#3a2430'; cursorColor = '#9e475c'; selectionBackground = '#dcc0c7'
        black = '#3a2430'; red = '#ae3249'; green = '#26704a'; yellow = '#8d520d'; blue = '#3461ad'; purple = '#9e475c'; cyan = '#24706e'; white = '#dcc0c7'
        brightBlack = '#5c4452'; brightRed = '#c8485f'; brightGreen = '#358a59'; brightYellow = '#ad6a1c'; brightBlue = '#4a73bd'; brightPurple = '#b8606f'; brightCyan = '#2e807d'; brightWhite = '#fbf4f5'
    }
    return @($rose, $dawn)
}
