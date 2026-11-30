CLASS lsc_zr_txo_codelist DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_codelist IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'CODELIST' iv_key_field = 'CLUUID' iv_action = 'CREATE' it_rows = create-codelist ).
    zcl_txo_audit=>log_rows( iv_type = 'CODELIST' iv_key_field = 'CLUUID' iv_action = 'UPDATE' it_rows = update-codelist ).
    zcl_txo_audit=>log_rows( iv_type = 'CODELIST' iv_key_field = 'CLUUID' iv_action = 'DELETE' it_rows = delete-codelist ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_CodeList DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR CodeList RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR CodeList~SetDefaults.

    METHODS ValidateKey FOR VALIDATE ON SAVE
      IMPORTING keys FOR CodeList~ValidateKey.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION CodeList~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION CodeList~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR CodeList RESULT result.
ENDCLASS.


CLASS lhc_CodeList IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                                    THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetDefaults.
    " Lista em maiúsculas e sem espaços nas pontas; código sem espaços nas pontas;
    " ativo por padrão. Só grava quando algo muda (evita disparar a si mesma).
    READ ENTITIES OF zr_txo_codelist IN LOCAL MODE
      ENTITY CodeList
        FIELDS ( ListName Code IsActive )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cl).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_codelist.
    DATA lv_list   TYPE c LENGTH 30.
    DATA lv_code   TYPE c LENGTH 30.
    DATA lv_active TYPE c LENGTH 1.

    LOOP AT lt_cl INTO DATA(ls_cl).
      lv_list   = to_upper( condense( ls_cl-ListName ) ).
      lv_code   = condense( ls_cl-Code ).
      lv_active = ls_cl-IsActive.
      IF lv_active IS INITIAL.
        lv_active = 'X'.
      ENDIF.

      IF lv_list <> ls_cl-ListName OR lv_code <> ls_cl-Code OR lv_active <> ls_cl-IsActive.
        APPEND VALUE #( %tky     = ls_cl-%tky
                        ListName = lv_list
                        Code     = lv_code
                        IsActive = lv_active
                        %control = VALUE #(
                          ListName = COND #( WHEN lv_list   <> ls_cl-ListName THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          Code     = COND #( WHEN lv_code   <> ls_cl-Code     THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          IsActive = COND #( WHEN lv_active <> ls_cl-IsActive THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_codelist IN LOCAL MODE
      ENTITY CodeList
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateKey.
    " Lista e código obrigatórios; o par (lista, código) é único.
    READ ENTITIES OF zr_txo_codelist IN LOCAL MODE
      ENTITY CodeList
        FIELDS ( ListName Code )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cl).

    DATA lv_text TYPE string.
    DATA lv_cnt  TYPE i.

    LOOP AT lt_cl INTO DATA(ls_cl).
      APPEND VALUE #( %tky        = ls_cl-%tky
                      %state_area = 'VALIDATE_KEY' )
        TO reported-codelist.

      CLEAR: lv_text, lv_cnt.
      IF ls_cl-ListName IS INITIAL.
        lv_text = |Informe a lista.|.
      ELSEIF ls_cl-Code IS INITIAL.
        lv_text = |Informe o código.|.
      ELSE.
        SELECT COUNT( * )
          FROM ztxo_codelist
          WHERE list_name =  @ls_cl-ListName
            AND code      =  @ls_cl-Code
            AND cl_uuid   <> @ls_cl-ClUuid
          INTO @lv_cnt.
        IF lv_cnt > 0.
          lv_text = |Código já existe nesta lista.|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_cl-%tky ) TO failed-codelist.
        APPEND VALUE #( %tky        = ls_cl-%tky
                        %state_area = 'VALIDATE_KEY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-Code = if_abap_behv=>mk-on )
          TO reported-codelist.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_codelist IN LOCAL MODE
      ENTITY CodeList FIELDS ( ClUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'CODELIST' iv_uuid = r-ClUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da lista de Listas técnicas: cria o job de carga (CODELIST).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'CODELIST'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok)
                  ev_text        = DATA(lv_text) ).

      IF lv_ok = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-success
                                 text     = lv_text ) )
          TO reported-codelist.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-codelist.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-codelist.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

