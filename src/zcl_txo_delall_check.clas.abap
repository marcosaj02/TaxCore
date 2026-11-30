CLASS zcl_txo_delall_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
ENDCLASS.


CLASS zcl_txo_delall_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).

    " ---------- CENTRO ----------
    MODIFY ENTITIES OF zr_txo_plant ENTITY Plant
      CREATE FIELDS ( Plant PlantName CompanyCode Uf ValidFrom )
      WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off Plant = `Z951` PlantName = `Centro a excluir`
                      CompanyCode = `T001` Uf = `SP` ValidFrom = '20260101' ) )
      MAPPED DATA(mp) FAILED DATA(fp) REPORTED DATA(rp).
    COMMIT ENTITIES.
    SELECT SINGLE plant_uuid FROM ztxo_plant WHERE plant = 'Z951' INTO @DATA(lv_p).
    MODIFY ENTITIES OF zr_txo_plant ENTITY Plant
      DELETE FROM VALUE #( ( PlantUuid = lv_p %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fp2) REPORTED DATA(rp2).
    IF fp2-plant IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_plant WHERE plant = 'Z951' INTO @DATA(n_p).
    out->write( |Centro: excluido = { xsdbool( n_p = 0 AND fp2-plant IS INITIAL ) } (esperado X)| ).

    " ---------- CENTRO DE CUSTO ----------
    MODIFY ENTITIES OF zr_txo_cctr ENTITY Cctr
      CREATE FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ValidFrom )
      WITH VALUE #( ( %cid = 'K1' %is_draft = if_abap_behv=>mk-off ControllingArea = `1000` CostCenter = `ZCC951`
                      CostCenterName = `CC a excluir` CompanyCode = `T001` ValidFrom = '20260101' ) )
      MAPPED DATA(mk) FAILED DATA(fk) REPORTED DATA(rk).
    COMMIT ENTITIES.
    SELECT SINGLE cctr_uuid FROM ztxo_cctr WHERE cost_center = 'ZCC951' INTO @DATA(lv_k).
    MODIFY ENTITIES OF zr_txo_cctr ENTITY Cctr
      DELETE FROM VALUE #( ( CctrUuid = lv_k %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fk2) REPORTED DATA(rk2).
    IF fk2-cctr IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_cctr WHERE cost_center = 'ZCC951' INTO @DATA(n_k).
    out->write( |Centro de custo: excluido = { xsdbool( n_k = 0 AND fk2-cctr IS INITIAL ) } (esperado X)| ).

    " ---------- CONTA (mais uma no plano SPED: pode excluir) ----------
    MODIFY ENTITIES OF zr_txo_glac ENTITY Glac
      CREATE FIELDS ( ChartOfAccounts GlAccount GlName ValidFrom )
      WITH VALUE #( ( %cid = 'G1' %is_draft = if_abap_behv=>mk-off ChartOfAccounts = `SPED` GlAccount = `9999999`
                      GlName = `Conta a excluir` ValidFrom = '20260101' ) )
      MAPPED DATA(mg) FAILED DATA(fg) REPORTED DATA(rg).
    COMMIT ENTITIES.
    SELECT SINGLE glac_uuid FROM ztxo_glac WHERE gl_account = '9999999' INTO @DATA(lv_g).
    MODIFY ENTITIES OF zr_txo_glac ENTITY Glac
      DELETE FROM VALUE #( ( GlacUuid = lv_g %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fg2) REPORTED DATA(rg2).
    IF fg2-glac IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_glac WHERE gl_account = '9999999' INTO @DATA(n_g).
    out->write( |Conta: excluida = { xsdbool( n_g = 0 AND fg2-glac IS INITIAL ) } (esperado X)| ).

    " ---------- REGIAO (nova excluivel; SP em uso recusada) ----------
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      CREATE FIELDS ( Country Region RegionName )
      WITH VALUE #( ( %cid = 'R1' %is_draft = if_abap_behv=>mk-off Country = `AR` Region = `Z99` RegionName = `Regiao a excluir` ) )
      MAPPED DATA(mr) FAILED DATA(fr) REPORTED DATA(rr).
    COMMIT ENTITIES.
    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'Z99' INTO @DATA(lv_r).
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      DELETE FROM VALUE #( ( RegionUuid = lv_r %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fr2) REPORTED DATA(rr2).
    IF fr2-reg IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_region WHERE region = 'Z99' INTO @DATA(n_r).
    out->write( |Regiao Z99: excluida = { xsdbool( n_r = 0 AND fr2-reg IS INITIAL ) } (esperado X)| ).

    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'SP' INTO @DATA(lv_sp).
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      DELETE FROM VALUE #( ( RegionUuid = lv_sp %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fr3) REPORTED DATA(rr3).
    ROLLBACK ENTITIES.
    out->write( |Regiao SP (em uso): recusada = { xsdbool( fr3-reg IS NOT INITIAL ) } (esperado X)| ).

    " ---------- RAIZ (com CNPJ: recusada) ----------
    SELECT SINGLE root_uuid FROM ztxo_root INTO @DATA(lv_root).
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      DELETE FROM VALUE #( ( RootUuid = lv_root %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fo) REPORTED DATA(ro).
    ROLLBACK ENTITIES.
    out->write( |Raiz com CNPJ: recusada = { xsdbool( fo-root IS NOT INITIAL ) } (esperado X)| ).

    " ---------- CNPJ ativo (recusado) ----------
    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000147' INTO @DATA(lv_c).
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      DELETE FROM VALUE #( ( CnpjUuid = lv_c %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fc) REPORTED DATA(rc).
    ROLLBACK ENTITIES.
    out->write( |CNPJ 0147 ativo: recusado = { xsdbool( fc-cnpj IS NOT INITIAL ) } (esperado X)| ).

    " ---------- PARAMETRO NAO CRITICO ----------
    MODIFY ENTITIES OF zr_txo_param ENTITY Param
      CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom )
      WITH VALUE #( ( %cid = 'A1' %is_draft = if_abap_behv=>mk-off ScopeType = `ROOT` ScopeKey = `44838979`
                      ParamCode = `ALLOW_IE_EXEMPT` ParamValue = `TRUE` DataType = `B` ValidFrom = '20260201' ) )
      MAPPED DATA(ma) FAILED DATA(fa) REPORTED DATA(ra).
    COMMIT ENTITIES.
    SELECT SINGLE par_uuid FROM ztxo_param WHERE scope_type = 'ROOT' AND param_code = 'ALLOW_IE_EXEMPT' INTO @DATA(lv_a).
    MODIFY ENTITIES OF zr_txo_param ENTITY Param
      DELETE FROM VALUE #( ( ParUuid = lv_a %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fa2) REPORTED DATA(ra2).
    IF fa2-param IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_param WHERE scope_type = 'ROOT' AND param_code = 'ALLOW_IE_EXEMPT' INTO @DATA(n_a).
    out->write( |Parametro nao critico: excluido = { xsdbool( n_a = 0 AND fa2-param IS INITIAL ) } (esperado X)| ).

    " ---------- LISTA TECNICA ----------
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      CREATE FIELDS ( ListName Code Description )
      WITH VALUE #( ( %cid = 'L1' %is_draft = if_abap_behv=>mk-off ListName = `ZTESTLIST` Code = `Z1` Description = `item a excluir` ) )
      MAPPED DATA(ml) FAILED DATA(fl) REPORTED DATA(rl).
    COMMIT ENTITIES.
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'ZTESTLIST' INTO @DATA(lv_l).
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      DELETE FROM VALUE #( ( ClUuid = lv_l %is_draft = if_abap_behv=>mk-off ) ) FAILED DATA(fl2) REPORTED DATA(rl2).
    IF fl2-codelist IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = 'ZTESTLIST' INTO @DATA(n_l).
    out->write( |Lista tecnica: excluida = { xsdbool( n_l = 0 AND fl2-codelist IS INITIAL ) } (esperado X)| ).

    " ---------- CARGA (job com itens: a cascata deve apagar os itens) ----------
    DATA(lv_nl)  = cl_abap_char_utilities=>newline.
    DATA(lv_csv) = `company_code;company_name;country;currency;chart_of_accounts;valid_from;valid_to;action` && lv_nl &&
                   `Z777;Empresa de teste;BRA;BRL;CAB;2026-01-01;;`.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv ).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `COMP` FileName = `teste_exclusao.csv` FileContent = lv_xml ) )
      MAPPED DATA(mj) FAILED DATA(fj) REPORTED DATA(rj).
    COMMIT ENTITIES.
    SELECT SINGLE job_uuid FROM ztxo_upljob WHERE file_name = 'teste_exclusao.csv' INTO @DATA(lv_j).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      EXECUTE Validate FROM VALUE #( ( JobUuid = lv_j ) ) FAILED DATA(fjv) REPORTED DATA(rjv).
    COMMIT ENTITIES.
    SELECT COUNT( * ) FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO @DATA(n_items0).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      DELETE FROM VALUE #( ( JobUuid = lv_j ) ) FAILED DATA(fj2) REPORTED DATA(rj2).
    IF fj2-job IS INITIAL. COMMIT ENTITIES. ELSE. ROLLBACK ENTITIES. ENDIF.
    SELECT COUNT( * ) FROM ztxo_upljob WHERE file_name = 'teste_exclusao.csv' INTO @DATA(n_j).
    SELECT COUNT( * ) FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO @DATA(n_items1).
    out->write( |Carga: itens antes { n_items0 }; excluida = { xsdbool( n_j = 0 AND fj2-job IS INITIAL ) }; itens depois { n_items1 } (esperado X e 0)| ).

    " Limpeza residual do teste (trilha de auditoria das criacoes e exclusoes)
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_plant INTO @DATA(c1).
    SELECT COUNT( * ) FROM ztxo_comp  INTO @DATA(c2).
    out->write( |Centros { c1 }, empresas { c2 } (seus dados intactos)| ).
  ENDMETHOD.

ENDCLASS.

