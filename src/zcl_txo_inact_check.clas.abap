CLASS zcl_txo_inact_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_inact_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Tenta encerrar a vigencia (valid_to ontem) de uma empresa EM USO (T001) e confere que e recusado.
    DATA(lv_yesterday) = CONV d( cl_abap_context_info=>get_system_date( ) - 1 ).
    SELECT SINGLE comp_uuid, valid_to FROM ztxo_comp WHERE company_code = 'T001' INTO @DATA(ls_t1).

    MODIFY ENTITIES OF zr_txo_comp ENTITY Comp
      UPDATE FIELDS ( ValidTo )
      WITH VALUE #( ( CompUuid = ls_t1-comp_uuid %is_draft = if_abap_behv=>mk-off ValidTo = lv_yesterday ) )
      FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_comp FAILED DATA(cf) REPORTED DATA(cr).
    DATA(lv_msg) = ``.
    LOOP AT cr-comp INTO DATA(ls_c) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    DATA(lv_refused) = xsdbool( f-comp IS NOT INITIAL OR cf-comp IS NOT INITIAL ).
    IF lv_refused = abap_true.
      ROLLBACK ENTITIES.
    ENDIF.
    SELECT SINGLE valid_to FROM ztxo_comp WHERE comp_uuid = @ls_t1-comp_uuid INTO @DATA(lv_after).
    out->write( |Encerrar vigencia da T001 (em uso): recusado = { lv_refused } (esperado X): { lv_msg }| ).
    out->write( |valid_to antes { ls_t1-valid_to }, depois { lv_after } (devem ser iguais)| ).
  ENDMETHOD.

ENDCLASS.

