CLASS zcl_txo_region_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    METHODS create
      IMPORTING iv_t TYPE string iv_country TYPE string iv_region TYPE string iv_name TYPE string.
ENDCLASS.


CLASS zcl_txo_region_test IMPLEMENTATION.

  METHOD create.
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      CREATE FIELDS ( Country Region RegionName )
      WITH VALUE #( ( %cid = 'R1' %is_draft = if_abap_behv=>mk-off Country = iv_country Region = iv_region RegionName = iv_name ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_region FAILED DATA(cf) REPORTED DATA(cr).
    IF m-reg IS NOT INITIAL AND f-reg IS INITIAL AND cf-reg IS INITIAL.
      mo_out->write( |[{ iv_t }] GRAVADO| ).
    ELSE.
      DATA(lv_msg) = ``.
      LOOP AT cr-reg INTO DATA(ls_r) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      mo_out->write( |[{ iv_t }] RECUSADO: { lv_msg }| ).
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).
    SELECT COUNT( * ) FROM ztxo_region INTO @DATA(lv_before).
    out->write( |Antes: { lv_before } regiões| ).
    out->write( |UF 'XX' válida antes? { zcl_txo_region=>is_active_uf( `XX` ) } (esperado vazio)| ).

    create( iv_t = `XX no Brasil (fora das 27)  ` iv_country = `BR` iv_region = `XX` iv_name = `Teste` ).
    create( iv_t = `região nova de outro país    ` iv_country = `AR` iv_region = `XX` iv_name = `Região de teste` ).
    create( iv_t = `SP duplicada               ` iv_country = `BR` iv_region = `SP` iv_name = `São Paulo` ).
    create( iv_t = `país inválido (minúsculas) ` iv_country = `b`  iv_region = `YY` iv_name = `Teste` ).
    create( iv_t = `região em minúsculas       ` iv_country = `BR` iv_region = `a1` iv_name = `Teste` ).
    create( iv_t = `sem nome                   ` iv_country = `AR` iv_region = `ZZ` iv_name = `` ).

    out->write( |UF 'XX' do BR válida depois? { zcl_txo_region=>is_active_uf( `XX` ) } (esperado vazio: a XX gravada é da Argentina)| ).

    SELECT SINGLE region_uuid, is_active FROM ztxo_region WHERE region = 'XX' INTO @DATA(ls_xx).
    out->write( |XX criada com ativo = '{ ls_xx-is_active }' (esperado X)| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      UPDATE FIELDS ( IsActive )
      WITH VALUE #( ( RegionUuid = ls_xx-region_uuid %is_draft = if_abap_behv=>mk-off IsActive = `` ) )
      FAILED DATA(f2) REPORTED DATA(r2).
    COMMIT ENTITIES RESPONSE OF zr_txo_region FAILED DATA(cf2) REPORTED DATA(cr2).
    out->write( |XX desativada: recusado? { xsdbool( f2-reg IS NOT INITIAL OR cf2-reg IS NOT INITIAL ) } (esperado vazio); UF 'XX' válida agora? { zcl_txo_region=>is_active_uf( `XX` ) } (esperado vazio)| ).

    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'SP' INTO @DATA(lv_sp).
    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      UPDATE FIELDS ( IsActive )
      WITH VALUE #( ( RegionUuid = lv_sp %is_draft = if_abap_behv=>mk-off IsActive = `` ) )
      FAILED DATA(f3) REPORTED DATA(r3).
    COMMIT ENTITIES RESPONSE OF zr_txo_region FAILED DATA(cf3) REPORTED DATA(cr3).
    DATA(lv_m3) = ``.
    LOOP AT cr3-reg INTO DATA(ls_c3) WHERE %msg IS BOUND.
      lv_m3 = lv_m3 && ls_c3-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    out->write( |SP (em uso) desativar: recusado = { xsdbool( f3-reg IS NOT INITIAL OR cf3-reg IS NOT INITIAL ) } (esperado X): { lv_m3 }| ).
    ROLLBACK ENTITIES.

    SELECT object_type, action, source FROM ztxo_audit WHERE changed_at >= @lv_since INTO TABLE @DATA(lt_aud).
    LOOP AT lt_aud INTO DATA(ls_a).
      out->write( |  auditoria: { ls_a-object_type } { ls_a-action } origem={ ls_a-source }| ).
    ENDLOOP.

    DELETE FROM ztxo_region WHERE region IN ( 'XX', 'ABC' ).
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_region INTO @DATA(lv_after).
    out->write( |Depois da limpeza: { lv_after } regiões (antes { lv_before })| ).
  ENDMETHOD.

ENDCLASS.

