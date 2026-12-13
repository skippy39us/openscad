// ===== INFORMATION ===== //
/*
 https://github.com/kennetek/gridfinity-rebuilt-openscad
*/

include <gridfinity-rebuilt-openscad/src/core/standard.scad>
include <gridfinity-rebuilt-openscad/src/core/gridfinity-baseplate.scad>
use <gridfinity-rebuilt-openscad/src/core/gridfinity-rebuilt-utility.scad>
use <gridfinity-rebuilt-openscad/src/core/gridfinity-rebuilt-holes.scad>
use <gridfinity-rebuilt-openscad/src/helpers/generic-helpers.scad>
use <gridfinity-rebuilt-openscad/src/helpers/grid.scad>

// ===== PARAMETERS ===== //

/* [Setup Parameters] */
$fa = 8;
$fs = 0.25;

/* [General Settings] */
gridx = 6; // 6 half-grid units = 3 full units (126 mm nominal)
gridy = 9; // 9 half-grid units = 4.5 full units (189 mm nominal)

// Half-grid cell size (21 mm instead of 42 mm)
grid_len = l_grid / 2;

/* [Baseplate Style & Drawer Fit] */
style_plate = 0; // [0:Minimal, 1:Weighted, 2:Skeletonized, 3:Screw-together, 4:Screw-together minimal]
distancex = 0;   // mm minimum drawer width (0 = use gridx * grid_len)
distancey = 0;   // mm minimum drawer depth (0 = use gridy * grid_len)
fitx = 0;        // [-1:1] padding offset X
fity = 0;        // [-1:1] padding offset Y

/* [Baseplate Hole Options] */
// Disable magnet/screw holes so 6 mm holes don't crowd the 21 mm half-grid cells
enable_magnet = false;
enable_screw = false;
style_hole = 0; // [0:none, 1:countersink, 2:counterbore]
hole_options = bundle_hole_options(false, enable_magnet, enable_screw, false, false, true);

/* [Rabbeted Drop-In Lid Settings] */
lid_plate_thickness = 2.0;    // mm (solid backing plate under z = 0)
lid_corner_radius = 3.75;     // mm (outer grid/plate corner radius)

// Stepped rabbet extending downward inside the upper bin's top opening
rabbet_depth = 2.5;           // mm (how far the rabbet drops below z = 0)
rabbet_rim_thickness = 2.0;   // mm (wall thickness of the rabbeted ring/skirt)
rabbet_inset_per_side = 1.85; // mm (accounts for 126x189 lid vs 125.5x188.5 bin + lip)
rabbet_clearance = 0.3;       // mm (clearance per side so it doesn't bind)

lid_w = gridx * grid_len; // 126 mm
lid_d = gridy * grid_len; // 189 mm

// ===== IMPLEMENTATION ===== //

module rounded_rect_2d(size_xy, r) {
    w = size_xy.x;
    d = size_xy.y;
    rad = max(0, min(r, w / 2, d / 2));
    if (rad > 0) {
        hull() {
            for (sx = [-1, 1]) {
                for (sy = [-1, 1]) {
                    translate([sx * (w / 2 - rad), sy * (d / 2 - rad)])
                        circle(r = rad);
                }
            }
        }
    } else {
        square([w, d], center = true);
    }
}

module lid_rabbet_step() {
    rab_outer_w = lid_w - 2 * (rabbet_inset_per_side + rabbet_clearance);
    rab_outer_d = lid_d - 2 * (rabbet_inset_per_side + rabbet_clearance);
    rab_inner_w = max(0, rab_outer_w - 2 * rabbet_rim_thickness);
    rab_inner_d = max(0, rab_outer_d - 2 * rabbet_rim_thickness);

    rab_outer_r = max(0, lid_corner_radius - rabbet_inset_per_side - rabbet_clearance);
    rab_inner_r = max(0, rab_outer_r - rabbet_rim_thickness);

    translate([0, 0, -lid_plate_thickness - rabbet_depth])
        linear_extrude(height = rabbet_depth)
            difference() {
                rounded_rect_2d([rab_outer_w, rab_outer_d], rab_outer_r);
                if (rab_inner_w > 0 && rab_inner_d > 0) {
                    rounded_rect_2d([rab_inner_w, rab_inner_d], rab_inner_r);
                }
            }
}

union() {
    // 6x9 half-grid (21 mm cell) Gridfinity baseplate on top
    color("tomato")
    gridfinityBaseplate(
        [gridx, gridy],
        grid_len,
        [distancex, distancey],
        style_plate,
        hole_options,
        style_hole,
        [fitx, fity]
    );

    // Solid backing plate closing the bottom of the lid
    translate([0, 0, -lid_plate_thickness])
        linear_extrude(height = lid_plate_thickness)
            rounded_rect_2d([lid_w, lid_d], lid_corner_radius);

    // Rabbeted step dropping inside the upper bin's top opening
    if (rabbet_depth > 0 && rabbet_rim_thickness > 0) {
        lid_rabbet_step();
    }
}
    // Solid backing plate closing the bottom of the lid
    translate([0, 0, -lid_plate_thickness])
        linear_extrude(height = lid_plate_thickness)
            rounded_rect_2d([lid_w, lid_d], lid_corner_radius);

    // Rabbeted step dropping inside the upper bin's top opening
    if (rabbet_depth > 0 && rabbet_rim_thickness > 0) {
        lid_rabbet_step();
    }

    // ===== CONSTRUCTION ===== //

    /**
     * @brief Create a baseplate.
     * @param grid_size_bases Number of Gridfinity bases.
     *        2d Vector. [x, y].
     *        Set to [0, 0] to auto calculate using min_size_mm.
     * @param length X,Y size of a single Gridfinity base.
     * @param min_size_mm Minimum size of the baseplate. [x, y]
     *                    Extra space is filled with solid material.
     *                    Enables "Fit to Drawer."
     * @param sp Baseplate Style
     * @param hole_options
     * @param sh Style of screw hole allowing the baseplate to be mounted to something.
     * @param fit_offset Determines where padding is added.
     */
    module gridfinityBaseplate(grid_size_bases, length, min_size_mm, sp, hole_options, sh, fit_offset = [0, 0]) {

        assert(is_list(grid_size_bases) && len(grid_size_bases) == 2,
            "grid_size_bases must be a 2d list");
        assert(is_list(min_size_mm) && len(min_size_mm) == 2,
            "min_size_mm must be a 2d list");
        assert(is_list(fit_offset) && len(fit_offset) == 2,
            "fit_offset must be a 2d list");
        assert(grid_size_bases.x > 0 || min_size_mm.x > 0,
            "Must have positive x grid amount!");
        assert(grid_size_bases.y > 0 || min_size_mm.y > 0,
            "Must have positive y grid amount!");

        additional_height = calculate_offset(sp, hole_options[1], sh);

        // Final height of the baseplate. In mm.
        baseplate_height_mm = additional_height + BASEPLATE_HEIGHT;

        // Final size in number of bases
        grid_size = [for (i = [0:1])
            grid_size_bases[i] == 0 ? floor(min_size_mm[i]/length) : grid_size_bases[i]];

        // Final size of the base before padding. In mm.
        grid_size_mm = concat(grid_size * length, [baseplate_height_mm]);

        // Final size, including padding. In mm.
        size_mm = [
            max(grid_size_mm.x, min_size_mm.x),
            max(grid_size_mm.y, min_size_mm.y),
            baseplate_height_mm
        ];

        // Amount of padding needed to fit to a specific drawer size. In mm.
        padding_mm = size_mm - grid_size_mm;

        is_padding_needed = padding_mm != [0, 0, 0];

        //Convert the fit offset to percent of how much will be added to the positive axes.
        // -1 : 1 -> 0 : 1
        fit_percent_positive = [for (i = [0:1]) (fit_offset[i] + 1) / 2];

        padding_start_point = -grid_size_mm/2 -
            [
                padding_mm.x * (1 - fit_percent_positive.x),
                padding_mm.y * (1 - fit_percent_positive.y),
                -grid_size_mm.z/2
            ];

        corner_points = [
            padding_start_point + [size_mm.x, size_mm.y, 0],
            padding_start_point + [0, size_mm.y, 0],
            padding_start_point,
            padding_start_point + [size_mm.x, 0, 0],
        ];

        echo(str("Number of Grids per axes (X, Y)]: ", grid_size));
        echo(str("Final size (in mm): ", size_mm));
        if (is_padding_needed) {
            echo(str("Padding +X (in mm): ", padding_mm.x * fit_percent_positive.x));
            echo(str("Padding -X (in mm): ", padding_mm.x * (1 - fit_percent_positive.x)));
            echo(str("Padding +Y (in mm): ", padding_mm.y * fit_percent_positive.y));
            echo(str("Padding -Y (in mm): ", padding_mm.y * (1 - fit_percent_positive.y)));
        }

        screw_together = sp == 3 || sp == 4;
        minimal = sp == 0 || sp == 4;

        difference() {
            union() {
                // Baseplate itself
                difference() {
                    translate(padding_start_point)
                    cube(size_mm);
                    // Replicated Single Baseplate piece
                    pattern_grid(grid_size, [length, length], true, true) {
                        if (minimal) {
                            translate([0, 0, -TOLLERANCE/2])
                            baseplate_cutter([length, length], baseplate_height_mm+TOLLERANCE);
                        } else {
                            translate([0, 0, additional_height+TOLLERANCE/2])
                            baseplate_cutter([length, length]);

                            // Bottom/through pattern for the solid baseplates.
                            if (sp == 1) {
                                cutter_weight();
                            } else if (sp == 2 || sp == 3) {
                                translate([0,0,-TOLLERANCE])
                                linear_extrude(additional_height + (2 * TOLLERANCE))
                                profile_skeleton();
                            }

                            // Add holes to the solid baseplates.
                            hole_pattern(){
                                // Manget hole
                                translate([0, 0, additional_height+TOLLERANCE])
                                mirror([0, 0, 1])
                                block_base_hole(hole_options);

                                translate([0,0,-TOLLERANCE])
                                if (sh == 1) {
                                    cutter_countersink();
                                } else if (sh == 2) {
                                    cutter_counterbore();
                                }
                            }
                        }
                    }
                }
            }

            // Round the outside corners (Including Padding)
            for(i = [0:len(corner_points) - 1]) {
                    point = corner_points[i];
                    translate([
                    point.x + (BASEPLATE_OUTER_RADIUS * -sign(point.x)),
                    point.y + (BASEPLATE_OUTER_RADIUS * -sign(point.y)),
                    0
                ])
                rotate([0, 0, i*90])
                square_baseplate_corner(additional_height, true);
            }

            if (screw_together) {
                translate([0, 0, additional_height/2])
                cutter_screw_together(grid_size.x, grid_size.y, length);
            }
        }
    }

    function calculate_offset(style_plate, enable_magnet, style_hole) =
        assert(style_plate >=0 && style_plate <=4)
        let (screw_together = style_plate == 3 || style_plate == 4)
        screw_together ? 6.75 :
        style_plate==0 ? 0 :
        style_plate==1 ? bp_h_bot :
        calculate_offset_skeletonized(enable_magnet, style_hole);

    function calculate_offset_skeletonized(enable_magnet, style_hole) =
        h_skel + (enable_magnet ? MAGNET_HOLE_DEPTH : 0) +
        (
            style_hole==0 ? d_screw :
            style_hole==1 ? BASEPLATE_SCREW_COUNTERSINK_ADDITIONAL_RADIUS : // Only works because countersink is at 45 degree angle!
            BASEPLATE_SCREW_COUNTERBORE_HEIGHT
        );

    module cutter_weight() {
        union() {
            linear_extrude(bp_cut_depth*2,center=true)
            square(bp_cut_size, center=true);
            pattern_circular(4)
            translate([0,10,0])
            linear_extrude(bp_rcut_depth*2,center=true)
            union() {
                square([bp_rcut_width, bp_rcut_length], center=true);
                translate([0,bp_rcut_length/2,0])
                circle(d=bp_rcut_width);
            }
        }
    }
    module hole_pattern(){
        pattern_circular(4)
        translate([l_grid/2-d_hole_from_side, l_grid/2-d_hole_from_side, 0]) {
            render();
            children();
        }
    }

    module cutter_countersink(){
        screw_hole(SCREW_HOLE_RADIUS + TOLLERANCE, 2*BASE_PROFILE_HEIGHT,
            false, BASEPLATE_SCREW_COUNTERSINK_ADDITIONAL_RADIUS);
    }

    module cutter_counterbore(){
        screw_radius = SCREW_HOLE_RADIUS + TOLLERANCE;
        counterbore_height = BASEPLATE_SCREW_COUNTERBORE_HEIGHT + 2*LAYER_HEIGHT;
        union(){
            cylinder(h=2*BASE_PROFILE_HEIGHT, r=screw_radius);
            difference() {
                cylinder(h = counterbore_height, r=BASEPLATE_SCREW_COUNTERBORE_RADIUS);
                make_hole_printable(screw_radius, BASEPLATE_SCREW_COUNTERBORE_RADIUS, counterbore_height);
            }
        }
    }

    /**
     * @brief Added or removed from the baseplate to square off or round the corners.
     * @param height Baseplate's height, excluding lip and clearance height.
     * @param subtract If the corner should be scaled to allow subtraction.
     */
    module square_baseplate_corner(height=0, subtract=false) {
        assert(height >= 0);
        assert(is_bool(subtract));

        subtract_ammount = subtract ? TOLLERANCE : 0;

        translate([0, 0, -subtract_ammount])
        linear_extrude(height + BASEPLATE_HEIGHT + (2 * subtract_ammount))
        difference() {
            square(BASEPLATE_OUTER_RADIUS + subtract_ammount , center=false);
            // TOLLERANCE needed to prevent a gap
            circle(r=BASEPLATE_OUTER_RADIUS - TOLLERANCE);
        }
    }

    /**
     * @brief 2d Cutter to skeletonize the baseplate.
     * @param size Width/Length of a single baseplate.  Only set if deviating from the standard!
     * @example difference(){
     *              cube(large_number);
     *              linear_extrude(large_number+TOLLERANCE)
     *              profile_skeleton();
     *          }
     */
    module profile_skeleton(size=l_grid) {
        l = baseplate_inner_size([size, size]).x;

        offset(r_skel)
        difference() {
            square(l-2*r_skel, center = true);

            hole_pattern()
            offset(MAGNET_HOLE_RADIUS+r_skel+2)
            square([l,l]);
        }
    }

    module cutter_screw_together(gx, gy, size = l_grid) {

        screw(gx, gy);
        rotate([0,0,90])
        screw(gy, gx);

        module screw(a, b) {
            copy_mirror([1,0,0])
            translate([a*size/2, 0, 0])
            pattern_grid([1, b], [1, size], true, true)
            pattern_grid([1, n_screws], [1, d_screw_head + screw_spacing], true, true)
            rotate([0,90,0])
            cylinder(h=size/2, d=d_screw, center = true);
        }
    }
