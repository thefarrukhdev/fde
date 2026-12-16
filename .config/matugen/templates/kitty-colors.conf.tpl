# Dynamic Matugen High-Contrast ANSI Palette
cursor                {{colors.on_surface.default.hex}}
cursor_text_color     {{colors.surface.default.hex}}

foreground            {{colors.on_surface.default.hex}}
background            {{colors.surface.default.hex}}
selection_foreground  {{colors.on_primary_container.default.hex}}
selection_background  {{colors.primary_container.default.hex}}
url_color             {{colors.primary.default.hex}}

# black
color0                {{colors.surface_container_low.default.hex}}
color8                {{colors.outline.default.hex}}

# red
color1                {{ "#f7768e" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}
color9                {{ "#ff899d" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}

# green
color2                {{ "#9ece6a" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}
color10               {{ "#b9f27c" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}

# yellow
color3                {{ "#e0af68" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}
color11               {{ "#ffd08a" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}

# blue
color4                {{colors.primary_fixed_dim.default.hex}}
color12               {{colors.primary.default.hex}}

# magenta
color5                {{colors.tertiary_fixed_dim.default.hex}}
color13               {{colors.tertiary.default.hex}}

# cyan
color6                {{ "#7dcfff" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}
color14               {{ "#a4daff" | to_color | harmonize: {{colors.primary.default.rgba}} | format: "hex" }}

# white
color7                {{colors.on_surface_variant.default.hex}}
color15               {{colors.on_surface.default.hex}}

# Tab bar and window borders follow the wallpaper too
tab_bar_background          {{colors.surface_container_lowest.default.hex}}
active_tab_foreground       {{colors.on_primary_container.default.hex}}
active_tab_background       {{colors.primary_container.default.hex}}
inactive_tab_foreground     {{colors.on_surface_variant.default.hex}}
inactive_tab_background     {{colors.surface_container.default.hex}}
active_border_color         {{colors.primary.default.hex}}
inactive_border_color       {{colors.outline_variant.default.hex}}
bell_border_color           {{colors.tertiary.default.hex}}
mark1_foreground            {{colors.surface.default.hex}}
mark1_background            {{colors.primary.default.hex}}
mark2_foreground            {{colors.surface.default.hex}}
mark2_background            {{colors.tertiary.default.hex}}
