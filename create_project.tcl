# Run from the project root in Vivado 2025.2:
#   vivado -mode batch -source scripts/create_project.tcl

set project_name "TrafficSignalPedestrianSafety"
set project_dir  "[file normalize "./vivado_project"]"

create_project $project_name $project_dir -part xc7a35tcpg236-1 -force
set_property board_part digilentinc.com: basys3:part0:1.2 [current_project]

add_files [glob ./src/*.v]
add_files -fileset constrs_1 ./constraints/basys3.xdc
add_files -fileset sim_1 ./sim/tb_traffic_signal_controller.v

set_property top traffic_signal_controller [current_fileset]
set_property top tb_traffic_signal_controller [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Project created. Open Vivado and run synthesis/implementation."
