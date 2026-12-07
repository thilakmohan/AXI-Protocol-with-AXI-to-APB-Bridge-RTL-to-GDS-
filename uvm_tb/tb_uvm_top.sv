`timescale 1ns/1ps

import uvm_pkg::*;
`include "uvm_macros.svh"

`include "axi4_seq_item.sv"
`include "axi4_master_driver.sv"
`include "axi4_master_monitor.sv"
`include "axi4_master_agent.sv"
`include "axi4_scoreboard.sv"
`include "axi4_coverage.sv"
`include "axi4_env.sv"
`include "axi4_sequences.sv"
`include "axi4_uvm_tests.sv"

module tb_uvm_top;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    logic clk;
    logic resetn;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        resetn = 1'b0;
        repeat (5) @(posedge clk);
        resetn = 1'b1;
    end

    axi4_if vif_m0 (clk, resetn);
    axi4_if vif_m1 (clk, resetn);
    axi4_if vif_m2 (clk, resetn);

    wire        uart_tx;
    wire        spi_sclk, spi_mosi, spi_cs_n;
    tri1        i2c_scl, i2c_sda;
    wire [31:0] gpio_o, gpio_oe;
    wire        gpio_irq, timer_irq, pwm_out, decode_error;

    axi4_system_top dut (
        .clk          (clk),
        .resetn       (resetn),

        .m0_awaddr    (vif_m0.awaddr),
        .m0_awid      (vif_m0.awid),
        .m0_awlen     (vif_m0.awlen),
        .m0_awsize    (vif_m0.awsize),
        .m0_awburst   (vif_m0.awburst),
        .m0_awvalid   (vif_m0.awvalid),
        .m0_awready   (vif_m0.awready),
        .m0_wdata     (vif_m0.wdata),
        .m0_wstrb     (vif_m0.wstrb),
        .m0_wlast     (vif_m0.wlast),
        .m0_wvalid    (vif_m0.wvalid),
        .m0_wready    (vif_m0.wready),
        .m0_bid       (vif_m0.bid),
        .m0_bresp     (vif_m0.bresp),
        .m0_bvalid    (vif_m0.bvalid),
        .m0_bready    (vif_m0.bready),
        .m0_araddr    (vif_m0.araddr),
        .m0_arid      (vif_m0.arid),
        .m0_arlen     (vif_m0.arlen),
        .m0_arsize    (vif_m0.arsize),
        .m0_arburst   (vif_m0.arburst),
        .m0_arvalid   (vif_m0.arvalid),
        .m0_arready   (vif_m0.arready),
        .m0_rdata     (vif_m0.rdata),
        .m0_rid       (vif_m0.rid),
        .m0_rresp     (vif_m0.rresp),
        .m0_rlast     (vif_m0.rlast),
        .m0_rvalid    (vif_m0.rvalid),
        .m0_rready    (vif_m0.rready),

        .m1_awaddr    (vif_m1.awaddr),
        .m1_awid      (vif_m1.awid),
        .m1_awlen     (vif_m1.awlen),
        .m1_awsize    (vif_m1.awsize),
        .m1_awburst   (vif_m1.awburst),
        .m1_awvalid   (vif_m1.awvalid),
        .m1_awready   (vif_m1.awready),
        .m1_wdata     (vif_m1.wdata),
        .m1_wstrb     (vif_m1.wstrb),
        .m1_wlast     (vif_m1.wlast),
        .m1_wvalid    (vif_m1.wvalid),
        .m1_wready    (vif_m1.wready),
        .m1_bid       (vif_m1.bid),
        .m1_bresp     (vif_m1.bresp),
        .m1_bvalid    (vif_m1.bvalid),
        .m1_bready    (vif_m1.bready),
        .m1_araddr    (vif_m1.araddr),
        .m1_arid      (vif_m1.arid),
        .m1_arlen     (vif_m1.arlen),
        .m1_arsize    (vif_m1.arsize),
        .m1_arburst   (vif_m1.arburst),
        .m1_arvalid   (vif_m1.arvalid),
        .m1_arready   (vif_m1.arready),
        .m1_rdata     (vif_m1.rdata),
        .m1_rid       (vif_m1.rid),
        .m1_rresp     (vif_m1.rresp),
        .m1_rlast     (vif_m1.rlast),
        .m1_rvalid    (vif_m1.rvalid),
        .m1_rready    (vif_m1.rready),

        .m2_awaddr    (vif_m2.awaddr),
        .m2_awid      (vif_m2.awid),
        .m2_awlen     (vif_m2.awlen),
        .m2_awsize    (vif_m2.awsize),
        .m2_awburst   (vif_m2.awburst),
        .m2_awvalid   (vif_m2.awvalid),
        .m2_awready   (vif_m2.awready),
        .m2_wdata     (vif_m2.wdata),
        .m2_wstrb     (vif_m2.wstrb),
        .m2_wlast     (vif_m2.wlast),
        .m2_wvalid    (vif_m2.wvalid),
        .m2_wready    (vif_m2.wready),
        .m2_bid       (vif_m2.bid),
        .m2_bresp     (vif_m2.bresp),
        .m2_bvalid    (vif_m2.bvalid),
        .m2_bready    (vif_m2.bready),
        .m2_araddr    (vif_m2.araddr),
        .m2_arid      (vif_m2.arid),
        .m2_arlen     (vif_m2.arlen),
        .m2_arsize    (vif_m2.arsize),
        .m2_arburst   (vif_m2.arburst),
        .m2_arvalid   (vif_m2.arvalid),
        .m2_arready   (vif_m2.arready),
        .m2_rdata     (vif_m2.rdata),
        .m2_rid       (vif_m2.rid),
        .m2_rresp     (vif_m2.rresp),
        .m2_rlast     (vif_m2.rlast),
        .m2_rvalid    (vif_m2.rvalid),
        .m2_rready    (vif_m2.rready),

        .uart_rx      (1'b1),
        .uart_tx      (uart_tx),
        .spi_sclk     (spi_sclk),
        .spi_mosi     (spi_mosi),
        .spi_miso     (1'b0),
        .spi_cs_n     (spi_cs_n),
        .i2c_scl      (i2c_scl),
        .i2c_sda      (i2c_sda),
        .gpio_i       (32'h0),
        .gpio_o       (gpio_o),
        .gpio_oe      (gpio_oe),
        .gpio_irq     (gpio_irq),
        .timer_irq    (timer_irq),
        .pwm_out      (pwm_out),
        .decode_error (decode_error)
    );

    initial begin
        uvm_config_db#(virtual axi4_if)::set(null, "uvm_test_top.env.m0_agent*", "vif", vif_m0);
        uvm_config_db#(virtual axi4_if)::set(null, "uvm_test_top.env.m1_agent*", "vif", vif_m1);
        uvm_config_db#(virtual axi4_if)::set(null, "uvm_test_top.env.m2_agent*", "vif", vif_m2);
        run_test("axi4_regression_test");
    end

endmodule
