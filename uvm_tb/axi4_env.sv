`ifndef AXI4_ENV_SV
`define AXI4_ENV_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_env extends uvm_env;
    `uvm_component_utils(axi4_env)

    axi4_master_agent m0_agent;
    axi4_master_agent m1_agent;
    axi4_master_agent m2_agent;
    axi4_scoreboard   scb;
    axi4_coverage     cov;

    function new(string name = "axi4_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        uvm_config_db#(int unsigned)::set(this, "m0_agent", "master_id", 0);
        uvm_config_db#(int unsigned)::set(this, "m1_agent", "master_id", 1);
        uvm_config_db#(int unsigned)::set(this, "m2_agent", "master_id", 2);

        m0_agent = axi4_master_agent::type_id::create("m0_agent", this);
        m1_agent = axi4_master_agent::type_id::create("m1_agent", this);
        m2_agent = axi4_master_agent::type_id::create("m2_agent", this);
        scb      = axi4_scoreboard::type_id::create("scb", this);
        cov      = axi4_coverage::type_id::create("cov", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        m0_agent.mon.ap.connect(scb.item_export);
        m1_agent.mon.ap.connect(scb.item_export);
        m2_agent.mon.ap.connect(scb.item_export);

        m0_agent.mon.ap.connect(cov.analysis_export);
        m1_agent.mon.ap.connect(cov.analysis_export);
        m2_agent.mon.ap.connect(cov.analysis_export);
    endfunction

endclass

`endif
