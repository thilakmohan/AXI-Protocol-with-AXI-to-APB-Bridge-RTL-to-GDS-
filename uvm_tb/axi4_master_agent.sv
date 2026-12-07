`ifndef AXI4_MASTER_AGENT_SV
`define AXI4_MASTER_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_master_agent extends uvm_agent;
    `uvm_component_utils(axi4_master_agent)

    uvm_sequencer #(axi4_seq_item) sqr;
    axi4_master_driver             drv;
    axi4_master_monitor            mon;
    int unsigned                   master_id;

    function new(string name = "axi4_master_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(int unsigned)::get(this, "", "master_id", master_id))
            master_id = 0;

        sqr = uvm_sequencer#(axi4_seq_item)::type_id::create("sqr", this);
        drv = axi4_master_driver::type_id::create("drv", this);
        mon = axi4_master_monitor::type_id::create("mon", this);
        drv.master_id = master_id;
        mon.master_id = master_id;
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        drv.seq_item_port.connect(sqr.seq_item_export);
    endfunction

endclass

`endif
