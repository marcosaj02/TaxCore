CLASS zcl_txo_valissue_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_valissue_test IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) = `company_code;company_name;country;currency;chart_of_accounts;valid_from;valid_to;action` && lv_nl &&
                   `T001;Empresa A;BRA;BRL;CAB;2026-01-01;;` && lv_nl &&
                   `;Sem codigo;BRA;BRL;CAB;2026-01-01;;` && lv_nl &&
                   `T003;Sem pais;;BRL;CAB;2026-01-01;;`.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv ).

    SELECT COUNT( * ) FROM ztxo_valissue INTO @DATA(lv_before).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `COMP` FileName = `teste_valissue.csv` FileContent = lv_xml ) )
      MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
    COMMIT ENTITIES RESPONSE OF zr_txo_upljob FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    IF ls_m-job IS INITIAL OR ls_f-job IS NOT INITIAL OR ls_cf-job IS NOT INITIAL.
      out->write( |Criação do job recusada.| ).
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.
    DATA(lv_job) = ls_m-job[ 1 ]-JobUuid.

    DO 2 TIMES.
      MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
        EXECUTE Validate FROM VALUE #( ( JobUuid = lv_job ) )
        FAILED DATA(ls_f2) REPORTED DATA(ls_r2).
      COMMIT ENTITIES RESPONSE OF zr_txo_upljob FAILED DATA(ls_cf2) REPORTED DATA(ls_cr2).

      SELECT status, total_rows, valid_rows, error_rows FROM ztxo_upljob WHERE job_uuid = @lv_job INTO @DATA(ls_job).
      ENDSELECT.
      SELECT COUNT( * ) FROM ztxo_valissue WHERE source_uuid = @lv_job AND status = 'O' INTO @DATA(lv_open).
      SELECT COUNT( * ) FROM ztxo_valissue WHERE source_uuid = @lv_job AND status = 'R' INTO @DATA(lv_res).
      out->write( |Validação { sy-index }: job { ls_job-status } total { ls_job-total_rows } válidas { ls_job-valid_rows } erros { ls_job-error_rows }; pendências abertas { lv_open }, resolvidas { lv_res }| ).
    ENDDO.

    SELECT entity_type, rule_code, severity, status, message_text FROM ztxo_valissue
      WHERE source_uuid = @lv_job AND status = 'O' INTO TABLE @DATA(lt_issue).
    LOOP AT lt_issue INTO DATA(ls_i).
      out->write( |  { ls_i-entity_type } { ls_i-rule_code } { ls_i-severity } { ls_i-status }: { ls_i-message_text }| ).
    ENDLOOP.

    DELETE FROM ztxo_valissue WHERE source_uuid = @lv_job.
    DELETE FROM ztxo_uplitem  WHERE job_uuid = @lv_job.
    DELETE FROM ztxo_upljob   WHERE job_uuid = @lv_job.
    SELECT COUNT( * ) FROM ztxo_valissue INTO @DATA(lv_after).
    SELECT COUNT( * ) FROM ztxo_upljob   INTO @DATA(lv_jobs).
    out->write( |Depois da limpeza: pendências { lv_after } (antes { lv_before }), jobs { lv_jobs }| ).
  ENDMETHOD.

ENDCLASS.

