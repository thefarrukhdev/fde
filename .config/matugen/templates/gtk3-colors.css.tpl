/* Dynamic Matugen — GTK3 Color Tokens */

@define-color primary {{colors.primary.default.hex}};
@define-color on_primary {{colors.on_primary.default.hex}};
@define-color primary_container {{colors.primary_container.default.hex}};
@define-color on_primary_container {{colors.on_primary_container.default.hex}};
@define-color secondary {{colors.secondary.default.hex}};
@define-color tertiary {{colors.tertiary.default.hex}};
@define-color error {{colors.error.default.hex}};
@define-color surface {{colors.surface.default.hex}};
@define-color surface_container_lowest {{colors.surface_container_lowest.default.hex}};
@define-color surface_container_low {{colors.surface_container_low.default.hex}};
@define-color surface_container {{colors.surface_container.default.hex}};
@define-color surface_container_high {{colors.surface_container_high.default.hex}};
@define-color surface_container_highest {{colors.surface_container_highest.default.hex}};
@define-color on_surface {{colors.on_surface.default.hex}};
@define-color on_surface_variant {{colors.on_surface_variant.default.hex}};
@define-color outline {{colors.outline.default.hex}};
@define-color outline_variant {{colors.outline_variant.default.hex}};

@define-color accent_color @primary;
@define-color accent_bg_color @primary;
@define-color accent_fg_color @on_primary;
@define-color window_bg_color @surface;
@define-color window_fg_color @on_surface;
@define-color view_bg_color @surface;
@define-color view_fg_color @on_surface;
@define-color headerbar_bg_color @surface_container_low;
@define-color headerbar_fg_color @on_surface;
@define-color card_bg_color {{colors.surface_container.default.rgba | set_alpha: 0.85}};
@define-color card_fg_color @on_surface;
@define-color popover_bg_color @surface_container;
@define-color popover_fg_color @on_surface;
@define-color dialog_bg_color @surface_container_low;
@define-color dialog_fg_color @on_surface;
@define-color sidebar_bg_color @surface_container_low;
@define-color sidebar_fg_color @on_surface;
