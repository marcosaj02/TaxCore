CLASS zcl_txo_regdel_diag DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_regdel_diag IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    SELECT SINGLE region_uuid FROM ztxo_region WHERE region = 'Z99' INTO @DATA(lv_r).
    IF sy-subrc <> 0.
      out->write( |Z99 nao existe.| ).
      RETURN.
    ENDIF.
    out->write( |Motivo da trava: [{ zcl_txo_del_guard=>reason( iv_entity = 'REGION' iv_uuid = lv_r ) }]| ).

    GET PERMISSIONS ONLY GLOBAL AUTHORIZATION ENTITY zr_txo_region
      REQUEST VALUE #( %delete = if_abap_behv=>mk-on ) RESULT DATA(ls_perm) FAILED DATA(fpm) REPORTED DATA(rpm).
    out->write( |Permissao global de excluir: { ls_perm-global-%delete } (0 = permitido)| ).

    MODIFY ENTITIES OF zr_txo_region ENTITY Reg
      DELETE FROM VALUE #( ( RegionUuid = lv_r %is_draft = if_abap_behv=>mk-off ) )
      FAILED DATA(f) REPORTED DATA(r).
    out->write( |Falhas: { lines( f-reg ) }| ).
    LOOP AT r-reg INTO DATA(ls_r) WHERE %msg IS BOUND.
      out->write( |  msg: { ls_r-%msg->if_message~get_text( ) }| ).
    ENDLOOP.
    IF f-reg IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Cause da falha em f-reg: { f-reg[ 1 ]-%fail-cause }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_region FAILED DATA(cf) REPORTED DATA(cr).
      LOOP AT cr-reg INTO DATA(ls_cr) WHERE %msg IS BOUND.
        out->write( |  commit msg: { ls_cr-%msg->if_message~get_text( ) }| ).
      ENDLOOP.
      SELECT COUNT( * ) FROM ztxo_region WHERE region = 'Z99' INTO @DATA(n).
      out->write( |Apos excluir: { n } registros (esperado 0)| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.

