#if !defined INCLUDE_SKY_CLOUDS_CONSTANTS
#define INCLUDE_SKY_CLOUDS_CONSTANTS

#include "/include/sky/atmosphere.glsl"

#ifdef WORLD_ARIA

const float aria_cloud_base_y = 64.0;
const float aria_cloud_thickness = 4.0;

const float clouds_cumulus_radius =
    planet_radius +
    CLOUDS_SCALE * (aria_cloud_base_y - SEA_LEVEL);

const float clouds_cumulus_thickness =
    CLOUDS_SCALE * aria_cloud_thickness;

#else

const float clouds_cumulus_radius =
    planet_radius + CLOUDS_CUMULUS_ALTITUDE;

const float clouds_cumulus_thickness =
    CLOUDS_CUMULUS_ALTITUDE * CLOUDS_CUMULUS_THICKNESS;

#endif

// While the camera is inside the cumulus layer, cumulus density is zero within
// the start distance and rises to full at the end distance, so terrain around
// the camera isn't drawn inside the cloud. The effect fades in over the margin
// below the layer and out over the margin above it. Distances are in blocks.
// The margin stays below the lowest cumulus altitude (400 m) at every cloud
// scale, so the sky map, which views from sea level, is never affected.
const float clouds_cumulus_near_fade_start = 128.0 * CLOUDS_SCALE;
const float clouds_cumulus_near_fade_end = 384.0 * CLOUDS_SCALE;
const float clouds_cumulus_near_fade_margin = 24.0 * CLOUDS_SCALE;

const float clouds_cumulus_top_radius =
    clouds_cumulus_radius + clouds_cumulus_thickness;

const float clouds_altocumulus_radius =
    planet_radius + CLOUDS_ALTOCUMULUS_ALTITUDE;
const float clouds_altocumulus_thickness =
    CLOUDS_ALTOCUMULUS_ALTITUDE * CLOUDS_ALTOCUMULUS_THICKNESS;
const float clouds_altocumulus_top_radius =
    clouds_altocumulus_radius + clouds_altocumulus_thickness;

const float clouds_cirrus_radius = planet_radius + CLOUDS_CIRRUS_ALTITUDE;
const float clouds_cirrus_thickness =
    CLOUDS_CIRRUS_ALTITUDE * CLOUDS_ALTOCUMULUS_THICKNESS;
const float clouds_cirrus_top_radius =
    clouds_cirrus_radius + clouds_cirrus_thickness;
const float clouds_cirrus_extinction_coeff = 0.15;
const float clouds_cirrus_scattering_coeff = clouds_cirrus_extinction_coeff;

const float clouds_noctilucent_altitude = 80000.0;
const float clouds_noctilucent_radius =
    planet_radius + clouds_noctilucent_altitude;

#endif // INCLUDE_SKY_CLOUDS_CONSTANTS
