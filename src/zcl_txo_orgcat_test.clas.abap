CLASS zcl_txo_orgcat_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out        TYPE REF TO if_oo_adt_classrun_out.
    DATA mt_comp       TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.
    DATA mt_plant      TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.
    DATA mt_cctr       TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.
    DATA mt_glac       TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.
    DATA mt_orgmap     TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.
    DATA mt_acclink    TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    METHODS t_comp
      IMPORTING iv_t TYPE string iv_code TYPE string iv_from TYPE d.
    METHODS t_plant
      IMPORTING iv_t TYPE string iv_plant TYPE string iv_comp TYPE string.
    METHODS t_cctr
      IMPORTING iv_t TYPE string iv_cc TYPE string iv_comp TYPE string.
    METHODS t_glac
      IMPORTING iv_t TYPE string iv_acc TYPE string.
    METHODS t_orgmap
      IMPORTING iv_t TYPE string iv_cnpj TYPE string iv_comp TYPE string iv_plant TYPE string
                iv_from TYPE d iv_to TYPE d.
    METHODS t_acclink
      IMPORTING iv_t TYPE string iv_cnpj TYPE string iv_comp TYPE string iv_cc TYPE string
                iv_ledger TYPE string iv_chart TYPE string iv_from TYPE d.
    METHODS parent_of
      IMPORTING iv_cnpj TYPE string
      RETURNING VALUE(rv_uuid) TYPE sysuuid_x16.
    METHODS say_ok
      IMPORTING iv_t TYPE string.
    METHODS say_no
      IMPORTING iv_t TYPE string iv_msg TYPE string.
ENDCLASS.


CLASS zcl_txo_orgcat_test IMPLEMENTATION.

  METHOD say_ok.
    mo_out->write( |[{ iv_t }] GRAVADO| ).
  ENDMETHOD.

  METHOD say_no.
    mo_out->write( |[{ iv_t }] RECUSADO: { iv_msg }| ).
  ENDMETHOD.

  METHOD parent_of.
    DATA lv_c TYPE c LENGTH 14.
    lv_c = iv_cnpj.
    SELECT cnpj_uuid FROM ztxo_cnpj WHERE cnpj = @lv_c ORDER BY valid_from DESCENDING INTO @rv_uuid UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD t_comp.
    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      CREATE FIELDS ( CompanyCode CompanyName Country Currency ChartOfAccounts ValidFrom )
      WITH VALUE #( ( %cid = 'C1' %is_draft = if_abap_behv=>mk-off CompanyCode = iv_code CompanyName = `Empresa de teste` Country = `BRA`
                      Currency = `BRL` ChartOfAccounts = `CAB` ValidFrom = iv_from ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_comp FAILED DATA(cf) REPORTED DATA(cr).
    IF f-comp IS INITIAL AND cf-comp IS INITIAL AND m-comp IS NOT INITIAL.
      APPEND m-comp[ 1 ]-CompUuid TO mt_comp.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-comp INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD t_plant.
    MODIFY ENTITIES OF zr_txo_plant ENTITY Plant
      CREATE FIELDS ( Plant PlantName CompanyCode ValidFrom )
      WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off Plant = iv_plant PlantName = `Centro de teste` CompanyCode = iv_comp ValidFrom = '20260101' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_plant FAILED DATA(cf) REPORTED DATA(cr).
    IF f-plant IS INITIAL AND cf-plant IS INITIAL AND m-plant IS NOT INITIAL.
      APPEND m-plant[ 1 ]-PlantUuid TO mt_plant.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-plant INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD t_cctr.
    MODIFY ENTITIES OF zr_txo_cctr ENTITY Cctr
      CREATE FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ValidFrom )
      WITH VALUE #( ( %cid = 'K1' %is_draft = if_abap_behv=>mk-off ControllingArea = `1000` CostCenter = iv_cc CostCenterName = `CC de teste`
                      CompanyCode = iv_comp ValidFrom = '20260101' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cctr FAILED DATA(cf) REPORTED DATA(cr).
    IF f-cctr IS INITIAL AND cf-cctr IS INITIAL AND m-cctr IS NOT INITIAL.
      APPEND m-cctr[ 1 ]-CctrUuid TO mt_cctr.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-cctr INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD t_glac.
    MODIFY ENTITIES OF zr_txo_glac ENTITY Glac
      CREATE FIELDS ( ChartOfAccounts GlAccount GlName ValidFrom )
      WITH VALUE #( ( %cid = 'G1' %is_draft = if_abap_behv=>mk-off ChartOfAccounts = `CAB` GlAccount = iv_acc GlName = `Conta de teste` ValidFrom = '20260101' ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_glac FAILED DATA(cf) REPORTED DATA(cr).
    IF f-glac IS INITIAL AND cf-glac IS INITIAL AND m-glac IS NOT INITIAL.
      APPEND m-glac[ 1 ]-GlacUuid TO mt_glac.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-glac INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD t_orgmap.
    DATA(lv_parent) = parent_of( iv_cnpj ).
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_OrgMap FIELDS ( CompanyCode Plant BusinessPlace ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = lv_parent %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'M1' %is_draft = if_abap_behv=>mk-off CompanyCode = iv_comp
                                           Plant = iv_plant
                                           BusinessPlace = |B{ substring( val = iv_cnpj off = 13 len = 1 ) }{ substring( val = |{ iv_plant }00| off = 0 len = 2 ) }|
                                           ValidFrom = iv_from ValidTo = iv_to ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    IF f-orgmap IS INITIAL AND cf-orgmap IS INITIAL AND m-orgmap IS NOT INITIAL.
      APPEND m-orgmap[ 1 ]-MapUuid TO mt_orgmap.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-orgmap INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD t_acclink.
    DATA(lv_parent) = parent_of( iv_cnpj ).
    MODIFY ENTITIES OF zr_txo_cnpj ENTITY Cnpj
      CREATE BY \_AccLink FIELDS ( CompanyCode ControllingArea CostCenter Ledger ChartOfAccounts ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = lv_parent %is_draft = if_abap_behv=>mk-off
                      %target = VALUE #( ( %cid = 'A1' %is_draft = if_abap_behv=>mk-off CompanyCode = iv_comp
                                           ControllingArea = `1000` CostCenter = iv_cc Ledger = iv_ledger
                                           ChartOfAccounts = iv_chart ValidFrom = iv_from ValidTo = '20991231' ) ) ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_cnpj FAILED DATA(cf) REPORTED DATA(cr).
    IF f-acclink IS INITIAL AND cf-acclink IS INITIAL AND m-acclink IS NOT INITIAL.
      APPEND m-acclink[ 1 ]-AccUuid TO mt_acclink.
      say_ok( iv_t ).
    ELSE.
      DATA(lv) = ``.
      LOOP AT cr-acclink INTO DATA(a) WHERE %msg IS BOUND.
        lv = lv && a-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      say_no( iv_t = iv_t iv_msg = lv ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(n1).
    SELECT COUNT( * ) FROM ztxo_orgmap INTO @DATA(n2).
    out->write( |Antes: empresas { n1 }, vínculos ORGMAP { n2 }| ).

    out->write( |--- Cadastros ---| ).
    t_comp( iv_t = `COMP 1000 válida          ` iv_code = `1000` iv_from = '20260101' ).
    t_comp( iv_t = `COMP 1000 sobreposta      ` iv_code = `1000` iv_from = '20260601' ).
    t_comp( iv_t = `COMP 2000 (outra empresa) ` iv_code = `2000` iv_from = '20260101' ).
    t_plant( iv_t = `PLANT 1001 da empresa 1000` iv_plant = `1001` iv_comp = `1000` ).
    t_plant( iv_t = `PLANT 1002 da empresa 9999` iv_plant = `1002` iv_comp = `9999` ).
    t_cctr( iv_t = `CCTR CC1000 da empresa 1000` iv_cc = `CC1000` iv_comp = `1000` ).
    t_cctr( iv_t = `CCTR CC9000 da empresa 9999` iv_cc = `CC9000` iv_comp = `9999` ).
    t_glac( iv_t = `GLAC CAB/1110000          ` iv_acc = `1110000` ).
    t_glac( iv_t = `GLAC CAB/1110000 duplicada` iv_acc = `1110000` ).

    out->write( |--- ORGMAP (CNPJ 0147 vigência desde 01/11/2026; 0228 de 01/09 a 31/12/2026) ---| ).
    t_orgmap( iv_t = `ORGMAP 0147 empresa 1000 centro 1001   ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_plant = `1001` iv_from = '20261101' iv_to = '20991231' ).
    t_orgmap( iv_t = `ORGMAP 0228 MESMO centro 1001          ` iv_cnpj = `44838979000228` iv_comp = `1000` iv_plant = `1001` iv_from = '20261101' iv_to = '20261231' ).
    t_orgmap( iv_t = `ORGMAP 0147 centro inexistente 1002    ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_plant = `1002` iv_from = '20261101' iv_to = '20991231' ).
    t_orgmap( iv_t = `ORGMAP 0147 centro 1001 da empresa 2000` iv_cnpj = `44838979000147` iv_comp = `2000` iv_plant = `1001` iv_from = '20261101' iv_to = '20991231' ).
    t_orgmap( iv_t = `ORGMAP 0147 vigência fora do CNPJ      ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_plant = `` iv_from = '20260601' iv_to = '20261031' ).

    out->write( |--- ACCLINK ---| ).
    t_acclink( iv_t = `ACCLINK 0147 completo              ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_cc = `CC1000` iv_ledger = `0L` iv_chart = `CAB` iv_from = '20261101' ).
    t_acclink( iv_t = `ACCLINK 0147 repetido na vigência  ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_cc = `CC1000` iv_ledger = `0L` iv_chart = `CAB` iv_from = '20261201' ).
    t_acclink( iv_t = `ACCLINK 0147 centro de custo CC9999` iv_cnpj = `44838979000147` iv_comp = `1000` iv_cc = `CC9999` iv_ledger = `0L` iv_chart = `CAB` iv_from = '20261101' ).
    t_acclink( iv_t = `ACCLINK 0147 ledger ZZ             ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_cc = `CC1000` iv_ledger = `ZZ` iv_chart = `CAB` iv_from = '20261101' ).
    t_acclink( iv_t = `ACCLINK 0147 CC de outra empresa   ` iv_cnpj = `44838979000147` iv_comp = `2000` iv_cc = `CC1000` iv_ledger = `0L` iv_chart = `CAB` iv_from = '20261101' ).
    t_acclink( iv_t = `ACCLINK 0147 plano sem contas XXXX ` iv_cnpj = `44838979000147` iv_comp = `1000` iv_cc = `` iv_ledger = `` iv_chart = `XXXX` iv_from = '20261101' ).

    " Limpeza: só o que este teste criou
    LOOP AT mt_acclink INTO DATA(u1).
      DELETE FROM ztxo_acclink WHERE acc_uuid = @u1.
    ENDLOOP.
    LOOP AT mt_orgmap INTO DATA(u2).
      DELETE FROM ztxo_orgmap WHERE map_uuid = @u2.
    ENDLOOP.
    LOOP AT mt_glac INTO DATA(u3).
      DELETE FROM ztxo_glac WHERE glac_uuid = @u3.
    ENDLOOP.
    LOOP AT mt_cctr INTO DATA(u4).
      DELETE FROM ztxo_cctr WHERE cctr_uuid = @u4.
    ENDLOOP.
    LOOP AT mt_plant INTO DATA(u5).
      DELETE FROM ztxo_plant WHERE plant_uuid = @u5.
    ENDLOOP.
    LOOP AT mt_comp INTO DATA(u6).
      DELETE FROM ztxo_comp WHERE comp_uuid = @u6.
    ENDLOOP.
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(n3).
    SELECT COUNT( * ) FROM ztxo_orgmap INTO @DATA(n4).
    out->write( |Depois da limpeza: empresas { n3 } (esperado { n1 }), ORGMAP { n4 } (esperado { n2 })| ).
  ENDMETHOD.

ENDCLASS.

