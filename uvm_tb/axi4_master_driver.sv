`ifndef AXI4_MASTER_DRIVER_SV
`define AXI4_MASTER_DRIVER_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_master_driver extends uvm_driver #(axi4_seq_item);
    `uvm_component_utils(axi4_master_driver)

    virtual axi4_if vif;
    int unsigned master_id;

    function new(string name = "axi4_master_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual axi4_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Virtual interface not found for axi4_master_driver")
    endfunction

    task reset_signals();
        vif.awaddr  <= 32'b0;
        vif.awid    <= 4'b0;
        vif.awlen   <= 8'b0;
        vif.awsize  <= 3'b010;
        vif.awburst <= 2'b01;
        vif.awvalid <= 1'b0;

        vif.wdata   <= 32'b0;
        vif.wstrb   <= 4'b0;
        vif.wlast   <= 1'b0;
        vif.wvalid  <= 1'b0;

        vif.bready  <= 1'b0;

        vif.araddr  <= 32'b0;
        vif.arid    <= 4'b0;
        vif.arlen   <= 8'b0;
        vif.arsize  <= 3'b010;
        vif.arburst <= 2'b01;
        vif.arvalid <= 1'b0;

        vif.rready  <= 1'b0;
    endtask

    task run_phase(uvm_phase phase);
        axi4_seq_item req;
        reset_signals();
        @(posedge vif.resetn);
        @(posedge vif.clk);

        forever begin
            seq_item_port.get_next_item(req);
            req.master_id = master_id;
            if (req.is_write)
                drive_write(req);
            else
                drive_read(req);
            seq_item_port.item_done();
        end
    endtask

    task automatic drive_aw(axi4_seq_item req);
        @(posedge vif.clk);
        vif.awaddr  <= req.addr;
        vif.awid    <= req.id;
        vif.awlen   <= req.len;
        vif.awsize  <= req.size;
        vif.awburst <= req.burst;
        vif.awvalid <= 1'b1;

        do @(posedge vif.clk);
        while (!(vif.awvalid && vif.awready));
        vif.awvalid <= 1'b0;
    endtask

    task automatic drive_w(axi4_seq_item req);
        for (int i = 0; i <= req.len; i++) begin
            @(posedge vif.clk);
            vif.wdata  <= req.wdata[i];
            vif.wstrb  <= req.wstrb[i];
            vif.wlast  <= (i == req.len);
            vif.wvalid <= 1'b1;

            do @(posedge vif.clk);
            while (!(vif.wvalid && vif.wready));
        end
        vif.wvalid <= 1'b0;
        vif.wlast  <= 1'b0;
    endtask

    task automatic drive_write(axi4_seq_item req);
        fork
            begin
                if (req.aw_w_order == 2) repeat (2) @(posedge vif.clk);
                drive_aw(req);
            end
            begin
                if (req.aw_w_order == 1) repeat (2) @(posedge vif.clk);
                drive_w(req);
            end
        join

        repeat (req.bready_delay) @(posedge vif.clk);
        vif.bready <= 1'b1;
        do @(posedge vif.clk);
        while (!(vif.bvalid && vif.bready));
        req.bid   = vif.bid;
        req.bresp = vif.bresp;
        vif.bready <= 1'b0;
    endtask

    task automatic drive_read(axi4_seq_item req);
        @(posedge vif.clk);
        vif.araddr  <= req.addr;
        vif.arid    <= req.id;
        vif.arlen   <= req.len;
        vif.arsize  <= req.size;
        vif.arburst <= req.burst;
        vif.arvalid <= 1'b1;

        do @(posedge vif.clk);
        while (!(vif.arvalid && vif.arready));
        vif.arvalid <= 1'b0;

        req.rdata = new[req.len + 1];
        req.rresp = new[req.len + 1];
        req.rlast = new[req.len + 1];

        for (int i = 0; i <= req.len; i++) begin
            repeat (req.rready_delay) @(posedge vif.clk);
            vif.rready <= 1'b1;
            do @(posedge vif.clk);
            while (!(vif.rvalid && vif.rready));
            req.rid      = vif.rid;
            req.rdata[i] = vif.rdata;
            req.rresp[i] = vif.rresp;
            req.rlast[i] = vif.rlast;
            vif.rready   <= 1'b0;
        end
    endtask

endclass

`endif
