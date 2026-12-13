include <BOSL2/std.scad>
include <BOSL2/threading.scad>
include <BOSL2/screws.scad>

$fn = 64;

my_screw_length=3;
my_screw_thread="5/8-20"; 
my_screw_spec   = str(my_screw_thread, ",", my_screw_length);

translate([30,30,30])
threaded_rod(
l=6*INCH,
d=.5*INCH,
pitch=INCH/20
); 

screw(
my_screw_spec,
head="socket",
drive="hex"
);

nut(
my_screw_thread
); 