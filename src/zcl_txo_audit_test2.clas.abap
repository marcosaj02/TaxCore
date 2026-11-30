CLASS zcl_txo_audit_test2 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mt_uuids TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    METHODS msgs
      IMPORTING it_rep       TYPE ANY TABLE
      RETURNING VALUE(rv_msg) TYPE string.

    METHODS report
      IMPORTING iv_t       TYPE string
                iv_ok      TYPE abap_boolean
                iv_uuid    TYPE sysuuid_x16 OPTIONAL
                iv_msg     TYPE string OPTIONAL.
ENDCLASS.


CLASS zcl_txo_audit_test2 IMPLEMENTATION.

  METHOD msgs.
    DATA lo_msg TYPE REF TO if_abap_behv_message.
    LOOP AT it_rep ASSIGNING FIELD-SYMBOL(<ls_r>).
      ASSIGN COMPONENT '%MSG' OF STRUCTURE <ls_r> TO FIELD-SYMBOL(<lv_m>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      CLEAR lo_msg.
      TRY.
          lo_msg ?= <lv_m>.
        CATCH cx_sy_move_cast_error.
          CONTINUE.
      ENDTRY.
      IF lo_msg IS BOUND.
        rv_msg = rv_msg && lo_msg->if_message~get_text( ) && | |.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD report.
    IF iv_ok = abap_true.
      APPEND iv_uuid TO mt_uuids.
      mo_out->write( |[{ iv_t }] GRAVADO| ).
    ELSE.
      mo_out->write( |[{ iv_t }] RECUSADO: { iv_msg }| ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).
    SELECT COUNT( * ) FROM ztxo_audit INTO @DATA(lv_audit_before).
    out->write( |Antes: auditoria { lv_audit_before }| ).

    " COMP
    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      CREATE FIELDS ( CompanyCode CompanyName Country Currency ValidFrom )
      WITH VALUE #( ( %cid = 'C1' %is_draft = if_abap_behv=>mk-off CompanyCode = `Z901` CompanyName = `Empresa auditoria` Country = `BRA` Currency = `BRL` ValidFrom = '20260101' ) )
      MAPPED DATA(m1) FAILED DATA(f1) REPORTED DATA(r1).
    COMMIT ENTITIES RESPONSE OF zr_txo_comp FAILED DATA(cf1) REPORTED DATA(cr1).
    report( iv_t = `COMP    ` iv_ok = xsdbool( m1-comp IS NOT INITIAL AND f1-comp IS INITIAL AND cf1-comp IS INITIAL )
            iv_uuid = COND #( WHEN m1-comp IS NOT INITIAL THEN m1-comp[ 1 ]-CompUuid ) iv_msg = msgs( cr1-comp ) ).

    " PLANT (usa a empresa criada acima)
    MODIFY ENTITIES OF zr_txo_plant ENTITY Plant
      CREATE FIELDS ( Plant PlantName CompanyCode ValidFrom )
      WITH VALUE #( ( %cid = 'P1' %is_draft = if_abap_behv=>mk-off Plant = `T101` PlantName = `Centro auditoria` CompanyCode = `Z901` ValidFrom = '20260101' ) )
      MAPPED DATA(m2) FAILED DATA(f2) REPORTED DATA(r2).
    COMMIT ENTITIES RESPONSE OF zr_txo_plant FAILED DATA(cf2) REPORTED DATA(cr2).
    report( iv_t = `PLANT   ` iv_ok = xsdbool( m2-plant IS NOT INITIAL AND f2-plant IS INITIAL AND cf2-plant IS INITIAL )
            iv_uuid = COND #( WHEN m2-plant IS NOT INITIAL THEN m2-plant[ 1 ]-PlantUuid ) iv_msg = msgs( cr2-plant ) ).

    " CCTR
    MODIFY ENTITIES OF zr_txo_cctr ENTITY Cctr
      CREATE FIELDS ( ControllingArea CostCenter CostCenterName CompanyCode ValidFrom )
      WITH VALUE #( ( %cid = 'K1' %is_draft = if_abap_behv=>mk-off ControllingArea = `T100` CostCenter = `CCZ901` CostCenterName = `CC auditoria` CompanyCode = `Z901` ValidFrom = '20260101' ) )
      MAPPED DATA(m3) FAILED DATA(f3) REPORTED DATA(r3).
    COMMIT ENTITIES RESPONSE OF zr_txo_cctr FAILED DATA(cf3) REPORTED DATA(cr3).
    report( iv_t = `CCTR    ` iv_ok = xsdbool( m3-cctr IS NOT INITIAL AND f3-cctr IS INITIAL AND cf3-cctr IS INITIAL )
            iv_uuid = COND #( WHEN m3-cctr IS NOT INITIAL THEN m3-cctr[ 1 ]-CctrUuid ) iv_msg = msgs( cr3-cctr ) ).

    " GLAC
    MODIFY ENTITIES OF zr_txo_glac ENTITY Glac
      CREATE FIELDS ( ChartOfAccounts GlAccount GlName ValidFrom )
      WITH VALUE #( ( %cid = 'G1' %is_draft = if_abap_behv=>mk-off ChartOfAccounts = `TCAB` GlAccount = `9990001` GlName = `Conta auditoria` ValidFrom = '20260101' ) )
      MAPPED DATA(m4) FAILED DATA(f4) REPORTED DATA(r4).
    COMMIT ENTITIES RESPONSE OF zr_txo_glac FAILED DATA(cf4) REPORTED DATA(cr4).
    report( iv_t = `GLAC    ` iv_ok = xsdbool( m4-glac IS NOT INITIAL AND f4-glac IS INITIAL AND cf4-glac IS INITIAL )
            iv_uuid = COND #( WHEN m4-glac IS NOT INITIAL THEN m4-glac[ 1 ]-GlacUuid ) iv_msg = msgs( cr4-glac ) ).

    " CODELIST
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      CREATE FIELDS ( ListName Code Description )
      WITH VALUE #( ( %cid = 'L1' %is_draft = if_abap_behv=>mk-off ListName = `ZTESTE` Code = `T1` Description = `Item de auditoria` ) )
      MAPPED DATA(m5) FAILED DATA(f5) REPORTED DATA(r5).
    COMMIT ENTITIES RESPONSE OF zr_txo_codelist FAILED DATA(cf5) REPORTED DATA(cr5).
    report( iv_t = `CODELIST` iv_ok = xsdbool( m5-codelist IS NOT INITIAL AND f5-codelist IS INITIAL AND cf5-codelist IS INITIAL )
            iv_uuid = COND #( WHEN m5-codelist IS NOT INITIAL THEN m5-codelist[ 1 ]-ClUuid ) iv_msg = msgs( cr5-codelist ) ).

    " PARAM (draft BO, criado direto como ativo)
    MODIFY ENTITIES OF zr_txo_param ENTITY Param
      CREATE FIELDS ( ScopeType ScopeKey ParamCode ParamValue DataType ValidFrom )
      WITH VALUE #( ( %cid = 'A1' %is_draft = if_abap_behv=>mk-off ScopeType = `CNPJ` ScopeKey = `44838979000228`
                      ParamCode = `ALLOW_IE_EXEMPT` ParamValue = `TRUE` DataType = `B` ValidFrom = '20261001' ) )
      MAPPED DATA(m6) FAILED DATA(f6) REPORTED DATA(r6).
    COMMIT ENTITIES RESPONSE OF zr_txo_param FAILED DATA(cf6) REPORTED DATA(cr6).
    report( iv_t = `PARAM   ` iv_ok = xsdbool( m6-param IS NOT INITIAL AND f6-param IS INITIAL AND cf6-param IS INITIAL )
            iv_uuid = COND #( WHEN m6-param IS NOT INITIAL THEN m6-param[ 1 ]-ParUuid ) iv_msg = msgs( cr6-param ) ).

    " ROOT (draft BO, criado direto como ativo)
    MODIFY ENTITIES OF zr_txo_root ENTITY Root
      CREATE FIELDS ( RootCnpj GroupName Description ProfileType ValidFrom )
      WITH VALUE #( ( %cid = 'T1' %is_draft = if_abap_behv=>mk-off RootCnpj = `TEST0001` GroupName = `Grupo auditoria` Description = `Teste` ProfileType = `PROP` ValidFrom = '20260101' ) )
      MAPPED DATA(m7) FAILED DATA(f7) REPORTED DATA(r7).
    COMMIT ENTITIES RESPONSE OF zr_txo_root FAILED DATA(cf7) REPORTED DATA(cr7).
    report( iv_t = `ROOT    ` iv_ok = xsdbool( m7-root IS NOT INITIAL AND f7-root IS INITIAL AND cf7-root IS INITIAL )
            iv_uuid = COND #( WHEN m7-root IS NOT INITIAL THEN m7-root[ 1 ]-RootUuid ) iv_msg = msgs( cr7-root ) ).

    " Trilha gravada
    SELECT object_type, action, source, actor
      FROM ztxo_audit
      WHERE changed_at >= @lv_since
      ORDER BY changed_at
      INTO TABLE @DATA(lt_aud).
    out->write( |Linhas de auditoria geradas: { lines( lt_aud ) } (esperado: uma CREATE por registro gravado = { lines( mt_uuids ) })| ).
    LOOP AT lt_aud INTO DATA(ls_a).
      out->write( |  { ls_a-object_type } { ls_a-action } origem={ ls_a-source } ator={ ls_a-actor }| ).
    ENDLOOP.

    " Limpeza: só o que este teste criou
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    DELETE FROM ztxo_root     WHERE root_cnpj = 'TEST0001'.
    DELETE FROM ztxo_param    WHERE scope_key = '44838979000228' AND scope_type = 'CNPJ'.
    DELETE FROM ztxo_codelist WHERE list_name = 'ZTESTE'.
    DELETE FROM ztxo_glac     WHERE chart_of_accounts = 'TCAB'.
    DELETE FROM ztxo_cctr     WHERE controlling_area = 'T100'.
    DELETE FROM ztxo_plant    WHERE plant = 'T101'.
    DELETE FROM ztxo_comp     WHERE company_code = 'Z901'.
    SELECT COUNT( * ) FROM ztxo_audit INTO @DATA(lv_audit_after).
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_comp).
    SELECT COUNT( * ) FROM ztxo_param INTO @DATA(lv_param).
    out->write( |Depois da limpeza: auditoria { lv_audit_after } (antes { lv_audit_before }), empresas { lv_comp }, parâmetros { lv_param } (esperado 2, os de teste anteriores)| ).
  ENDMETHOD.

ENDCLASS.

