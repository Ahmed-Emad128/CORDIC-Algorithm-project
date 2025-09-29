
vlib work
vlog -work work "D:/final_cordic/my_cordic.v"
vlog -work work "D:/final_cordic/CORDIC_tb.v"
vlog -work work "D:/final_cordic/quad_logic.v"
vlog -work work "D:/final_cordic/top.v"
vsim -voptargs=+acc work.CORDIC_tb

add wave *
run -all
#quit -sim