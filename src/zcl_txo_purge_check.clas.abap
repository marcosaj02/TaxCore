CLASS zcl_txo_purge_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_purge_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -3 ).
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) = `company_code;company_name;country;currency;chart_of_accounts;valid_from;valid_to;action` && lv_nl &&
                   `Z701;Empresa expurgo;BRA;BRL;CAB;2026-01-01;;`.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv ).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `COMP` FileName = `teste_expurgo.csv` FileContent = lv_xml ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT SINGLE job_uuid FROM ztxo_upljob WHERE file_name = 'teste_expurgo.csv' INTO @DATA(lv_j).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      EXECUTE Validate FROM VALUE #( ( JobUuid = lv_j ) ) FAILED DATA(fv) REPORTED DATA(rv).
    COMMIT ENTITIES.

    SELECT SINGLE file_content FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(lv_file0).
    SELECT payload_json FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO TABLE @DATA(lt_pl0).
    out->write( |Antes: arquivo { xstrlen( lv_file0 ) } bytes; itens com payload: { lines( lt_pl0 ) }; payload[1] tem { strlen( lt_pl0[ 1 ]-payload_json ) } caracteres| ).

    " Envelhece a carga: criada ha 200 dias
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    DATA(lv_old) = cl_abap_tstmp=>subtractsecs( tstmp = lv_now secs = 200 * 86400 ).
    UPDATE ztxo_upljob SET created_at = @lv_old WHERE job_uuid = @lv_j.
    COMMIT WORK.

    DATA(ls_dry) = zcl_txo_purge=>run( abap_true ).
    out->write( |Simulacao: arquivos { ls_dry-files }, payloads { ls_dry-payloads }, log do push { ls_dry-push_log } (esperado pelo menos 1, 1, 0)| ).
    SELECT SINGLE file_content FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(lv_file1).
    out->write( |Depois da simulacao o arquivo continua com { xstrlen( lv_file1 ) } bytes (esperado igual ao antes)| ).

    zcl_txo_purge=>run( abap_false ).
    COMMIT WORK.
    SELECT SINGLE file_content FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(lv_file2).
    SELECT payload_json FROM ztxo_uplitem WHERE job_uuid = @lv_j INTO TABLE @DATA(lt_pl2).
    out->write( |Depois do expurgo: arquivo { xstrlen( lv_file2 ) } bytes (esperado 0); payload[1] com { strlen( lt_pl2[ 1 ]-payload_json ) } caracteres (esperado 0)| ).
    SELECT SINGLE status, total_rows FROM ztxo_upljob WHERE job_uuid = @lv_j INTO @DATA(ls_job).
    out->write( |O job em si permanece: status { ls_job-status }, linhas { ls_job-total_rows }| ).

    " Limpeza
    DELETE FROM ztxo_uplitem WHERE job_uuid = @lv_j.
    DELETE FROM ztxo_valissue WHERE source_uuid = @lv_j.
    DELETE FROM ztxo_upljob WHERE job_uuid = @lv_j.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_upljob INTO @DATA(lv_n).
    out->write( |Limpeza: jobs { lv_n } (os de antes continuam)| ).
  ENDMETHOD.

ENDCLASS.

