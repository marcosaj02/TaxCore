CLASS zcl_txo_cpfmask_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_cpfmask_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -3 ).
    SELECT SINGLE cnpj_uuid FROM ztxo_cnpj WHERE cnpj = '44838979000228' INTO @DATA(lv_c).
    SELECT code FROM ztxo_codelist WHERE list_name = 'SIGNAT_ROLE' AND is_active = 'X' INTO @DATA(lv_role) UP TO 1 ROWS.
    ENDSELECT.
    SELECT COUNT( * ) FROM ztxo_signat WHERE cnpj_uuid = @lv_c INTO @DATA(lv_s0).

    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) = `cnpj;person_name;cpf;role_code;email;phone;is_primary;valid_from;valid_to;action` && lv_nl &&
                   |44838979000228;Responsavel de teste;11144477735;{ lv_role };teste@exemplo.com;;X;2026-09-01;2026-12-31;|.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv ).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `SIGNAT` FileName = `teste_cpf.csv` FileContent = lv_xml ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT SINGLE job_uuid FROM ztxo_upljob WHERE file_name = 'teste_cpf.csv' INTO @DATA(lv_j).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      EXECUTE Validate FROM VALUE #( ( JobUuid = lv_j ) ) FAILED DATA(fv) REPORTED DATA(rv).
    COMMIT ENTITIES.
    SELECT SINGLE status FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(lv_st1).
    SELECT payload_json FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO TABLE @DATA(lt_pl1).
    out->write( |Depois de validar: status { lv_st1 }; payload tem o CPF em claro? { xsdbool( lines( lt_pl1 ) > 0 AND find( val = lt_pl1[ 1 ]-payload_json sub = `11144477735` ) >= 0 ) } (esperado X)| ).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      EXECUTE CommitLoad FROM VALUE #( ( JobUuid = lv_j ) ) FAILED DATA(fc) REPORTED DATA(rc).
    DATA(lv_msg) = ``.
    LOOP AT rc-job INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF fc-job IS NOT INITIAL.
      ROLLBACK ENTITIES.
      out->write( |Efetivar RECUSADO: { lv_msg }| ).
    ELSE.
      COMMIT ENTITIES.
      SELECT SINGLE status FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(lv_st2).
      SELECT COUNT( * ) FROM ztxo_signat WHERE cnpj_uuid = @lv_c INTO @DATA(lv_s1).
      SELECT payload_json FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO TABLE @DATA(lt_pl2).
      out->write( |Depois de efetivar: status { lv_st2 }; responsaveis { lv_s0 } -> { lv_s1 }| ).
      LOOP AT lt_pl2 INTO DATA(lv_p).
        out->write( |  payload: { lv_p-payload_json }| ).
        out->write( |  CPF ainda em claro no payload? { xsdbool( find( val = lv_p-payload_json sub = `11144477735` ) >= 0 ) } (esperado vazio)| ).
      ENDLOOP.
    ENDIF.

    " limpeza
    DELETE FROM ztxo_signat WHERE cnpj_uuid = @lv_c.
    DELETE FROM ztxo_uplitem WHERE job_uuid = @lv_j.
    DELETE FROM ztxo_valissue WHERE source_uuid = @lv_j.
    DELETE FROM ztxo_upljob WHERE job_uuid = @lv_j.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_signat INTO @DATA(lv_all).
    out->write( |Limpeza: responsaveis no total { lv_all } (esperado 1: o do CNPJ 0147)| ).
  ENDMETHOD.

ENDCLASS.

