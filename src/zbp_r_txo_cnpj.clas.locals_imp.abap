CLASS lsc_zr_txo_cnpj DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_cnpj IMPLEMENTATION.

  METHOD save_modified.
    " ORG-VAL-050: toda alteração gera auditoria (CNPJ e filhos). Só INSERT, sem COMMIT.
    zcl_txo_audit=>log_rows( iv_type = 'CNPJ'    iv_key_field = 'CNPJUUID' iv_action = 'CREATE' it_rows = create-cnpj ).
    zcl_txo_audit=>log_rows( iv_type = 'CNPJ'    iv_key_field = 'CNPJUUID' iv_action = 'UPDATE' it_rows = update-cnpj ).
    zcl_txo_audit=>log_rows( iv_type = 'CNPJ'    iv_key_field = 'CNPJUUID' iv_action = 'DELETE' it_rows = delete-cnpj ).

    zcl_txo_audit=>log_rows( iv_type = 'IE'      iv_key_field = 'IEUUID'   iv_action = 'CREATE' it_rows = create-ie ).
    zcl_txo_audit=>log_rows( iv_type = 'IE'      iv_key_field = 'IEUUID'   iv_action = 'UPDATE' it_rows = update-ie ).
    zcl_txo_audit=>log_rows( iv_type = 'IE'      iv_key_field = 'IEUUID'   iv_action = 'DELETE' it_rows = delete-ie ).

    zcl_txo_audit=>log_rows( iv_type = 'IM'      iv_key_field = 'IMUUID'   iv_action = 'CREATE' it_rows = create-im ).
    zcl_txo_audit=>log_rows( iv_type = 'IM'      iv_key_field = 'IMUUID'   iv_action = 'UPDATE' it_rows = update-im ).
    zcl_txo_audit=>log_rows( iv_type = 'IM'      iv_key_field = 'IMUUID'   iv_action = 'DELETE' it_rows = delete-im ).

    zcl_txo_audit=>log_rows( iv_type = 'ADDR'    iv_key_field = 'ADDRUUID' iv_action = 'CREATE' it_rows = create-addr ).
    zcl_txo_audit=>log_rows( iv_type = 'ADDR'    iv_key_field = 'ADDRUUID' iv_action = 'UPDATE' it_rows = update-addr ).
    zcl_txo_audit=>log_rows( iv_type = 'ADDR'    iv_key_field = 'ADDRUUID' iv_action = 'DELETE' it_rows = delete-addr ).

    zcl_txo_audit=>log_rows( iv_type = 'SIGNAT'  iv_key_field = 'SIGUUID'  iv_action = 'CREATE' it_rows = create-signat ).
    zcl_txo_audit=>log_rows( iv_type = 'SIGNAT'  iv_key_field = 'SIGUUID'  iv_action = 'UPDATE' it_rows = update-signat ).
    zcl_txo_audit=>log_rows( iv_type = 'SIGNAT'  iv_key_field = 'SIGUUID'  iv_action = 'DELETE' it_rows = delete-signat ).

    zcl_txo_audit=>log_rows( iv_type = 'ORGMAP'  iv_key_field = 'MAPUUID'  iv_action = 'CREATE' it_rows = create-orgmap ).
    zcl_txo_audit=>log_rows( iv_type = 'ORGMAP'  iv_key_field = 'MAPUUID'  iv_action = 'UPDATE' it_rows = update-orgmap ).
    zcl_txo_audit=>log_rows( iv_type = 'ORGMAP'  iv_key_field = 'MAPUUID'  iv_action = 'DELETE' it_rows = delete-orgmap ).

    zcl_txo_audit=>log_rows( iv_type = 'ACCLINK' iv_key_field = 'ACCUUID'  iv_action = 'CREATE' it_rows = create-acclink ).
    zcl_txo_audit=>log_rows( iv_type = 'ACCLINK' iv_key_field = 'ACCUUID'  iv_action = 'UPDATE' it_rows = update-acclink ).
    zcl_txo_audit=>log_rows( iv_type = 'ACCLINK' iv_key_field = 'ACCUUID'  iv_action = 'DELETE' it_rows = delete-acclink ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_OrgMap DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR OrgMap RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR OrgMap~SetInitialStatus.

    METHODS NormalizeOrgMap FOR DETERMINE ON MODIFY
      IMPORTING keys FOR OrgMap~NormalizeOrgMap.

    METHODS ValidateOrgMap FOR VALIDATE ON SAVE
      IMPORTING keys FOR OrgMap~ValidateOrgMap.

    METHODS ValidateOrgMapValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR OrgMap~ValidateOrgMapValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION OrgMap~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR OrgMap RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION OrgMap~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION OrgMap~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION OrgMap~reject RESULT result.
ENDCLASS.


CLASS lhc_OrgMap IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'ORGMAP' iv_uuid = <c>-MapUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY OrgMap UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-orgmap.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-orgmap.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'ORGMAP' iv_uuid = <c>-MapUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY OrgMap UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-orgmap.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-orgmap.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'ORGMAP' iv_uuid = <c>-MapUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY OrgMap UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-orgmap.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-orgmap.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload (IAM na Fase 6).
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetInitialStatus.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_map).

    DELETE lt_map WHERE Status IS NOT INITIAL.
    CHECK lt_map IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_map IN lt_map LET lv_st = zcl_txo_status=>initial( 'ORGMAP' ) IN
                      ( %tky   = ls_map-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD NormalizeOrgMap.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        FIELDS ( CompanyCode Plant FiscalUnit BusinessPlace CnpjUuid ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_map).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\OrgMap.
    LOOP AT lt_map INTO DATA(ls_map).
      DATA(lv_comp)  = to_upper( condense( ls_map-CompanyCode ) ).
      DATA(lv_plant) = to_upper( condense( ls_map-Plant ) ).
      DATA(lv_unit)  = to_upper( condense( ls_map-FiscalUnit ) ).
      IF lv_comp <> ls_map-CompanyCode OR lv_plant <> ls_map-Plant OR lv_unit <> ls_map-FiscalUnit.
        APPEND VALUE #( %tky        = ls_map-%tky
                        CompanyCode = lv_comp
                        Plant       = lv_plant
                        FiscalUnit  = lv_unit
                        %control    = VALUE #( CompanyCode = if_abap_behv=>mk-on
                                               Plant = if_abap_behv=>mk-on
                                               FiscalUnit = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateOrgMap.
    " ORG-VAL-009: a empresa existe e está ativa. ORG-VAL-018 / 057: o centro existe,
    " está ativo e pertence à empresa informada.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        FIELDS ( CompanyCode Plant FiscalUnit BusinessPlace CnpjUuid ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_map).

    DATA lv_text   TYPE string.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_comp4  TYPE c LENGTH 4.
    DATA lv_plant4 TYPE c LENGTH 4.
    DATA lv_pl_cmp TYPE c LENGTH 4.

    LOOP AT lt_map INTO DATA(ls_map).
      APPEND VALUE #( %tky        = ls_map-%tky
                      %state_area = 'VALIDATE_ORGMAP' )
        TO reported-orgmap.

      CLEAR lv_text.
      lv_comp4  = ls_map-CompanyCode.
      lv_plant4 = ls_map-Plant.

      IF NOT matches( val = condense( ls_map-CompanyCode ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Empresa: use até 4 letras ou números.|.
      ELSEIF ls_map-BusinessPlace IS INITIAL.
        lv_text = |Informe o business place.|.
      ELSEIF NOT matches( val = condense( ls_map-BusinessPlace ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Business place: até 4 letras ou números.|.
      ELSEIF zcl_txo_ibge=>business_place_taken( iv_company = ls_map-CompanyCode iv_bp = ls_map-BusinessPlace
                                                  iv_map_uuid = ls_map-MapUuid iv_cnpj_uuid = ls_map-CnpjUuid
                                                  iv_from = ls_map-ValidFrom iv_to = ls_map-ValidTo ) = abap_true.
        lv_text = |Business place já vinculado a outro CNPJ.|.
      ELSEIF ls_map-FiscalUnit IS NOT INITIAL AND NOT matches( val = condense( ls_map-FiscalUnit ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Unidade fiscal: até 4 letras ou números.|.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Empresa não cadastrada ou inativa.|.
        ELSEIF ls_map-Plant IS NOT INITIAL.
          SELECT company_code FROM ztxo_plant
            WHERE plant = @lv_plant4 AND status IN ( 'A', 'N', 'V' )
            INTO @lv_pl_cmp UP TO 1 ROWS.
          ENDSELECT.
          IF sy-subrc <> 0.
            lv_text = |Centro não cadastrado ou inativo.|.
          ELSE.
            SELECT SINGLE @abap_true FROM ztxo_plant
              WHERE plant = @lv_plant4 AND company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
            IF sy-subrc <> 0.
              lv_text = |Centro não pertence à empresa.|.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_map-%tky ) TO failed-orgmap.
        APPEND VALUE #( %tky        = ls_map-%tky
                        %state_area = 'VALIDATE_ORGMAP'
                        %msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                             text     = lv_text )
                        %element-CompanyCode = if_abap_behv=>mk-on )
          TO reported-orgmap.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateOrgMapValidity.
    " ORG-VAL-020: vigência dentro da do CNPJ. ORG-VAL-057: o mesmo centro não vincula a
    " dois CNPJs na mesma vigência, nem repete o vínculo no mesmo CNPJ.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap
        FIELDS ( CompanyCode Plant ValidFrom ValidTo Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_map)
      ENTITY OrgMap BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap
        FIELDS ( CompanyCode Plant ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text   TYPE string.
    DATA lv_cnt    TYPE i.
    DATA lv_init   TYPE d.
    DATA lv_comp4  TYPE c LENGTH 4.
    DATA lv_plant4 TYPE c LENGTH 4.

    LOOP AT lt_map INTO DATA(ls_map).
      APPEND VALUE #( %tky        = ls_map-%tky
                      %state_area = 'VALIDATE_ORGMAP_VALIDITY' )
        TO reported-orgmap.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_map-ValidFrom iv_to = ls_map-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_map-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_map-ValidFrom
                                            iv_to    = ls_map-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSE.
              " Repetido no mesmo CNPJ (irmãos, inclusive rascunho)
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid    = <ls_parent>-CnpjUuid
                     AND MapUuid    <> ls_map-MapUuid
                     AND CompanyCode = ls_map-CompanyCode
                     AND Plant       = ls_map-Plant
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_map-ValidFrom
                                               iv_to1   = ls_map-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_true.
                  lv_text = |Vínculo já existe na vigência.|.
                  EXIT.
                ENDIF.
              ENDLOOP.

              " O mesmo centro em OUTRO CNPJ na mesma vigência
              IF lv_text IS INITIAL AND ls_map-Plant IS NOT INITIAL.
                lv_comp4  = ls_map-CompanyCode.
                lv_plant4 = ls_map-Plant.
                DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_map-ValidTo ).
                SELECT COUNT( * )
                  FROM ztxo_orgmap
                  WHERE company_code =  @lv_comp4
                    AND plant        =  @lv_plant4
                    AND cnpj_uuid    <> @<ls_parent>-CnpjUuid
                    AND status       IN ( 'N', 'V', 'A' )
                    AND valid_from   <= @lv_to_eff
                    AND ( valid_to = @lv_init OR valid_to >= @ls_map-ValidFrom )
                  INTO @lv_cnt.
                IF lv_cnt > 0.
                  IF ls_map-Status <> 'V'.
                    lv_text = |Centro já vinculado a outro CNPJ na vigência.|.
                  ENDIF.
                ENDIF.
              ENDIF.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_map-%tky ) TO failed-orgmap.
        APPEND VALUE #( %tky        = ls_map-%tky
                        %state_area = 'VALIDATE_ORGMAP_VALIDITY'
                        %msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                             text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-orgmap.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'ORGMAP'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok)
                  ev_text        = DATA(lv_text) ).

      IF lv_ok = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text ) )
          TO reported-orgmap.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-orgmap.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text ) )
          TO reported-orgmap.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_AccLink DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR AccLink RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR AccLink~SetInitialStatus.

    METHODS NormalizeAccLink FOR DETERMINE ON MODIFY
      IMPORTING keys FOR AccLink~NormalizeAccLink.

    METHODS ValidateAccLink FOR VALIDATE ON SAVE
      IMPORTING keys FOR AccLink~ValidateAccLink.

    METHODS ValidateAccLinkValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR AccLink~ValidateAccLinkValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION AccLink~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR AccLink RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION AccLink~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION AccLink~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION AccLink~reject RESULT result.
ENDCLASS.


CLASS lhc_AccLink IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'ACCLINK' iv_uuid = <c>-AccUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY AccLink UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-acclink.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-acclink.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'ACCLINK' iv_uuid = <c>-AccUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY AccLink UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-acclink.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-acclink.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'ACCLINK' iv_uuid = <c>-AccUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY AccLink UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-acclink.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-acclink.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload (IAM na Fase 6).
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetInitialStatus.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_acc).

    DELETE lt_acc WHERE Status IS NOT INITIAL.
    CHECK lt_acc IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_acc IN lt_acc LET lv_st = zcl_txo_status=>initial( 'ACCLINK' ) IN
                      ( %tky   = ls_acc-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD NormalizeAccLink.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        FIELDS ( CompanyCode ControllingArea CostCenter Ledger ChartOfAccounts Currency ValuationArea )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_acc).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\AccLink.
    LOOP AT lt_acc INTO DATA(ls_acc).
      DATA(lv_comp)  = to_upper( condense( ls_acc-CompanyCode ) ).
      DATA(lv_area)  = to_upper( condense( ls_acc-ControllingArea ) ).
      DATA(lv_cctr)  = to_upper( condense( ls_acc-CostCenter ) ).
      DATA(lv_ledg)  = to_upper( condense( ls_acc-Ledger ) ).
      DATA(lv_chart) = to_upper( condense( ls_acc-ChartOfAccounts ) ).
      DATA(lv_curr)  = to_upper( condense( ls_acc-Currency ) ).
      DATA(lv_val)   = to_upper( condense( ls_acc-ValuationArea ) ).
      IF lv_comp <> ls_acc-CompanyCode OR lv_area <> ls_acc-ControllingArea OR lv_cctr <> ls_acc-CostCenter
         OR lv_ledg <> ls_acc-Ledger OR lv_chart <> ls_acc-ChartOfAccounts OR lv_curr <> ls_acc-Currency
         OR lv_val <> ls_acc-ValuationArea.
        APPEND VALUE #( %tky            = ls_acc-%tky
                        CompanyCode     = lv_comp
                        ControllingArea = lv_area
                        CostCenter      = lv_cctr
                        Ledger          = lv_ledg
                        ChartOfAccounts = lv_chart
                        Currency        = lv_curr
                        ValuationArea   = lv_val
                        %control        = VALUE #( CompanyCode = if_abap_behv=>mk-on
                                                   ControllingArea = if_abap_behv=>mk-on
                                                   CostCenter = if_abap_behv=>mk-on
                                                   Ledger = if_abap_behv=>mk-on
                                                   ChartOfAccounts = if_abap_behv=>mk-on
                                                   Currency = if_abap_behv=>mk-on
                                                   ValuationArea = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateAccLink.
    " ORG-VAL-058: o centro de custo, o plano de contas e o ledger existem e estão ativos;
    " o centro de custo pertence à empresa. ORG-VAL-009: a empresa existe e está ativa.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        FIELDS ( CompanyCode ControllingArea CostCenter Ledger ChartOfAccounts )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_acc).

    DATA lv_text   TYPE string.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_comp4  TYPE c LENGTH 4.
    DATA lv_area4  TYPE c LENGTH 4.
    DATA lv_cc10   TYPE c LENGTH 10.
    DATA lv_chart4 TYPE c LENGTH 4.
    DATA lv_ledg30 TYPE c LENGTH 30.
    DATA lv_cc_cmp TYPE c LENGTH 4.

    LOOP AT lt_acc INTO DATA(ls_acc).
      APPEND VALUE #( %tky        = ls_acc-%tky
                      %state_area = 'VALIDATE_ACCLINK' )
        TO reported-acclink.

      CLEAR lv_text.
      lv_comp4  = ls_acc-CompanyCode.
      lv_area4  = ls_acc-ControllingArea.
      lv_cc10   = ls_acc-CostCenter.
      lv_chart4 = ls_acc-ChartOfAccounts.
      lv_ledg30 = ls_acc-Ledger.

      IF NOT matches( val = condense( ls_acc-CompanyCode ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Empresa: use até 4 letras ou números.|.
      ELSE.
        SELECT SINGLE @abap_true FROM ztxo_comp
          WHERE company_code = @lv_comp4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Empresa não cadastrada ou inativa.|.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL AND ls_acc-CostCenter IS NOT INITIAL.
        IF ls_acc-ControllingArea IS INITIAL.
          lv_text = |Informe a área de controladoria.|.
        ELSE.
          SELECT company_code FROM ztxo_cctr
            WHERE controlling_area = @lv_area4 AND cost_center = @lv_cc10 AND status IN ( 'A', 'N', 'V' )
            INTO @lv_cc_cmp UP TO 1 ROWS.
          ENDSELECT.
          IF sy-subrc <> 0.
            lv_text = |Centro de custo não cadastrado ou inativo.|.
          ELSEIF lv_cc_cmp <> lv_comp4.
            lv_text = |Centro de custo não pertence à empresa.|.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL AND ls_acc-ChartOfAccounts IS NOT INITIAL.
        SELECT SINGLE @abap_true FROM ztxo_glac
          WHERE chart_of_accounts = @lv_chart4 AND status IN ( 'A', 'N', 'V' ) INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Plano de contas sem contas cadastradas.|.
        ENDIF.
      ENDIF.

      IF lv_text IS INITIAL AND ls_acc-Ledger IS NOT INITIAL.
        SELECT SINGLE @abap_true FROM ztxo_codelist
          WHERE list_name = 'LEDGER' AND code = @lv_ledg30 AND is_active = 'X' INTO @lv_ok.
        IF sy-subrc <> 0.
          lv_text = |Ledger não cadastrado na lista.|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_acc-%tky ) TO failed-acclink.
        APPEND VALUE #( %tky        = ls_acc-%tky
                        %state_area = 'VALIDATE_ACCLINK'
                        %msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                             text     = lv_text )
                        %element-CompanyCode = if_abap_behv=>mk-on )
          TO reported-acclink.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateAccLinkValidity.
    " ORG-VAL-020: vigência dentro da do CNPJ. O mesmo vínculo (empresa + área + centro de
    " custo + ledger) não se repete com vigência sobreposta no CNPJ.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink
        FIELDS ( CompanyCode ControllingArea CostCenter Ledger ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_acc)
      ENTITY AccLink BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_AccLink
        FIELDS ( CompanyCode ControllingArea CostCenter Ledger ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_acc INTO DATA(ls_acc).
      APPEND VALUE #( %tky        = ls_acc-%tky
                      %state_area = 'VALIDATE_ACCLINK_VALIDITY' )
        TO reported-acclink.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_acc-ValidFrom iv_to = ls_acc-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_acc-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_acc-ValidFrom
                                            iv_to    = ls_acc-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSE.
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid        = <ls_parent>-CnpjUuid
                     AND AccUuid        <> ls_acc-AccUuid
                     AND CompanyCode     = ls_acc-CompanyCode
                     AND ControllingArea = ls_acc-ControllingArea
                     AND CostCenter      = ls_acc-CostCenter
                     AND Ledger          = ls_acc-Ledger
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_acc-ValidFrom
                                               iv_to1   = ls_acc-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_true.
                  lv_text = |Vínculo contábil já existe na vigência.|.
                  EXIT.
                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_acc-%tky ) TO failed-acclink.
        APPEND VALUE #( %tky        = ls_acc-%tky
                        %state_area = 'VALIDATE_ACCLINK_VALIDITY'
                        %msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                             text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-acclink.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'ACCLINK'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok)
                  ev_text        = DATA(lv_text) ).

      IF lv_ok = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text ) )
          TO reported-acclink.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-acclink.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text ) )
          TO reported-acclink.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Signat DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Signat RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Signat~SetInitialStatus.

    METHODS NormalizeSignat FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Signat~NormalizeSignat.

    METHODS ValidateSignat FOR VALIDATE ON SAVE
      IMPORTING keys FOR Signat~ValidateSignat.

    METHODS ValidateSignatValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Signat~ValidateSignatValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Signat~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Signat RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Signat~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Signat~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Signat~reject RESULT result.
ENDCLASS.


CLASS lhc_Signat IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'SIGNAT' iv_uuid = <c>-SigUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Signat UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-signat.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-signat.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'SIGNAT' iv_uuid = <c>-SigUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Signat UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-signat.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-signat.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'SIGNAT' iv_uuid = <c>-SigUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Signat UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-signat.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-signat.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) e ZTXO_FUNC (EXPORT_SENS) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Todo signatário nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_sig).

    DELETE lt_sig WHERE Status IS NOT INITIAL.
    CHECK lt_sig IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_sig IN lt_sig LET lv_st = zcl_txo_status=>initial( 'SIGNAT' ) IN
                      ( %tky   = ls_sig-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD NormalizeSignat.
    " CPF só com dígitos (sem . - e espaços); função em maiúsculas; e-mail sem espaços
    " nas pontas e em minúsculas. Também mantém CpfMasked (LGPD) em dia nos rascunhos,
    " onde o campo calculado da CDS não é reavaliado. Só grava quando algo muda.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        FIELDS ( Cpf RoleCode Email CpfMasked )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_sig).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\Signat.
    DATA lv_cpf    TYPE c LENGTH 11.
    DATA lv_role   TYPE c LENGTH 4.
    DATA lv_mail   TYPE c LENGTH 241.
    DATA lv_mask   TYPE c LENGTH 14.

    LOOP AT lt_sig INTO DATA(ls_sig).
      lv_cpf  = zcl_txo_cpf=>normalize( ls_sig-Cpf ).
      lv_role = to_upper( condense( ls_sig-RoleCode ) ).
      lv_mail = to_lower( condense( ls_sig-Email ) ).
      CLEAR lv_mask.
      IF lv_cpf IS NOT INITIAL.
        lv_mask = zcl_txo_cpf=>mask( lv_cpf ).
      ENDIF.

      IF lv_cpf <> ls_sig-Cpf OR lv_role <> ls_sig-RoleCode
         OR lv_mail <> ls_sig-Email OR lv_mask <> ls_sig-CpfMasked.
        APPEND VALUE #( %tky      = ls_sig-%tky
                        Cpf       = lv_cpf
                        RoleCode  = lv_role
                        Email     = lv_mail
                        CpfMasked = lv_mask
                        %control  = VALUE #(
                          Cpf       = COND #( WHEN lv_cpf  <> ls_sig-Cpf       THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          RoleCode  = COND #( WHEN lv_role <> ls_sig-RoleCode  THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          Email     = COND #( WHEN lv_mail <> ls_sig-Email     THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          CpfMasked = COND #( WHEN lv_mask <> ls_sig-CpfMasked THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateSignat.
    " ORG-VAL-026: CPF com 11 dígitos e dígito verificador. ORG-VAL-027: e-mail válido
    " (e recomendado para o principal: só alerta). A função precisa existir na lista
    " técnica SIGNAT_ROLE (ORG-VAL-029): conferida pela ajuda de pesquisa da tela e
    " pelo adaptador da carga. As mensagens nunca trazem o CPF (LGPD).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        FIELDS ( PersonName Cpf RoleCode Email IsPrimary )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_sig).

    DATA lv_text TYPE string.
    DATA lv_mail TYPE string.
    DATA lv_role TYPE string.
    DATA lv_name TYPE string.

    LOOP AT lt_sig INTO DATA(ls_sig).
      APPEND VALUE #( %tky        = ls_sig-%tky
                      %state_area = 'VALIDATE_SIGNAT' )
        TO reported-signat.

      CLEAR lv_text.
      lv_mail = condense( ls_sig-Email ).
      lv_role = condense( ls_sig-RoleCode ).
      lv_name = condense( ls_sig-PersonName ).

      IF lv_name IS INITIAL.
        lv_text = |Informe o nome.|.
      ELSEIF zcl_txo_cpf=>is_valid( ls_sig-Cpf ) = abap_false.
        lv_text = |CPF inválido (11 dígitos e dígito verificador).|.
      ELSEIF NOT matches( val = lv_role pcre = `[A-Z0-9]{1,4}` ).
        lv_text = |Função: informe o código (até 4 caracteres).|.
      ELSEIF ls_sig-IsPrimary IS NOT INITIAL AND ls_sig-IsPrimary <> 'X'.
        lv_text = |Principal: use X ou deixe vazio.|.
      ELSEIF lv_mail IS NOT INITIAL AND NOT matches( val = lv_mail pcre = `[^@\s]+@[^@\s]+\.[^@\s]+` ).
        lv_text = |E-mail inválido.|.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_sig-%tky ) TO failed-signat.
        APPEND VALUE #( %tky        = ls_sig-%tky
                        %state_area = 'VALIDATE_SIGNAT'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-Cpf = if_abap_behv=>mk-on )
          TO reported-signat.
      ELSEIF ls_sig-IsPrimary = 'X' AND lv_mail IS INITIAL.
        " Alerta: não entra em failed, então não bloqueia o salvamento
        APPEND VALUE #( %tky        = ls_sig-%tky
                        %state_area = 'VALIDATE_SIGNAT'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-warning
                                        text     = |E-mail é recomendado para o principal.| )
                        %element-Email = if_abap_behv=>mk-on )
          TO reported-signat.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateSignatValidity.
    " ORG-VAL-030: um principal por CNPJ/função/vigência. A mesma pessoa não pode
    " repetir a mesma função com vigência sobreposta (chave natural da ET).
    " ORG-VAL-028: vigência dentro da vigência do CNPJ pai. Lê o pai e os
    " irmãos por EML (valem também os que estão em draft).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat
        FIELDS ( Cpf RoleCode IsPrimary ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_sig)
      ENTITY Signat BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat
        FIELDS ( Cpf RoleCode IsPrimary ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_sig INTO DATA(ls_sig).
      APPEND VALUE #( %tky        = ls_sig-%tky
                      %state_area = 'VALIDATE_SIGNAT_VALIDITY' )
        TO reported-signat.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_sig-ValidFrom iv_to = ls_sig-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_sig-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_sig-ValidFrom
                                            iv_to    = ls_sig-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSE.
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid  = <ls_parent>-CnpjUuid
                     AND SigUuid  <> ls_sig-SigUuid
                     AND RoleCode  = ls_sig-RoleCode
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_sig-ValidFrom
                                               iv_to1   = ls_sig-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_false.
                  CONTINUE.
                ENDIF.
                IF ls_sib-Cpf = ls_sig-Cpf.
                  lv_text = |Pessoa já cadastrada nesta função e vigência.|.
                  EXIT.
                ELSEIF ls_sig-IsPrimary = 'X' AND ls_sib-IsPrimary = 'X'.
                  lv_text = |Já existe principal nesta função e vigência.|.
                  EXIT.
                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_sig-%tky ) TO failed-signat.
        APPEND VALUE #( %tky        = ls_sig-%tky
                        %state_area = 'VALIDATE_SIGNAT_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-signat.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da tabela de signatários: cria o job de carga (SIGNAT).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'SIGNAT'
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
          TO reported-signat.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-signat.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text )
                        %element-Cpf = if_abap_behv=>mk-off )
          TO reported-signat.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Addr DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Addr RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Addr~SetInitialStatus.

    METHODS NormalizeAddr FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Addr~NormalizeAddr.

    METHODS ValidateAddr FOR VALIDATE ON SAVE
      IMPORTING keys FOR Addr~ValidateAddr.

    METHODS ValidateAddrValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Addr~ValidateAddrValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Addr~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Addr RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Addr~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Addr~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Addr~reject RESULT result.
ENDCLASS.


CLASS lhc_Addr IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'ADDR' iv_uuid = <c>-AddrUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Addr UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-addr.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-addr.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'ADDR' iv_uuid = <c>-AddrUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Addr UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-addr.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-addr.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'ADDR' iv_uuid = <c>-AddrUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Addr UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-addr.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-addr.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Todo endereço nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_addr).

    DELETE lt_addr WHERE Status IS NOT INITIAL.
    CHECK lt_addr IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_addr IN lt_addr LET lv_st = zcl_txo_status=>initial( 'ADDR' ) IN
                      ( %tky   = ls_addr-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD NormalizeAddr.
    " Tipo, país e UF em maiúsculas (país BRA por padrão); CEP sem . - / e espaços.
    " Só grava quando algo muda (evita disparar a si mesma).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        FIELDS ( AddrType Country Uf PostalCode )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_addr).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\Addr.
    DATA lv_type   TYPE c LENGTH 2.
    DATA lv_ctry   TYPE c LENGTH 3.
    DATA lv_uf     TYPE c LENGTH 2.
    DATA lv_cep    TYPE c LENGTH 8.

    LOOP AT lt_addr INTO DATA(ls_addr).
      lv_type = to_upper( condense( ls_addr-AddrType ) ).
      lv_ctry = to_upper( condense( ls_addr-Country ) ).
      IF lv_ctry IS INITIAL.
        lv_ctry = 'BRA'.
      ENDIF.
      lv_uf  = to_upper( condense( ls_addr-Uf ) ).
      lv_cep = replace( val = condense( ls_addr-PostalCode ) pcre = `[.\-/ ]` with = `` occ = 0 ).

      IF lv_type <> ls_addr-AddrType OR lv_ctry <> ls_addr-Country
         OR lv_uf <> ls_addr-Uf OR lv_cep <> ls_addr-PostalCode.
        APPEND VALUE #( %tky       = ls_addr-%tky
                        AddrType   = lv_type
                        Country    = lv_ctry
                        Uf         = lv_uf
                        PostalCode = lv_cep
                        %control   = VALUE #(
                          AddrType   = COND #( WHEN lv_type <> ls_addr-AddrType   THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          Country    = COND #( WHEN lv_ctry <> ls_addr-Country    THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          Uf         = COND #( WHEN lv_uf   <> ls_addr-Uf         THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          PostalCode = COND #( WHEN lv_cep  <> ls_addr-PostalCode THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateAddr.
    " ORG-VAL-023: UF (e município, se informado) válidos quando o país é BRA.
    " ORG-VAL-022: CEP com 8 dígitos é só ALERTA (não bloqueia). A lista oficial de
    " municípios (CodeList IBGE) ainda não existe: só se confere o formato.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        FIELDS ( AddrType Country Uf MunicipalityCode PostalCode )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_addr).

    DATA lv_text TYPE string.
    DATA lv_cep  TYPE string.
    DATA lv_mun  TYPE string.

    LOOP AT lt_addr INTO DATA(ls_addr).
      APPEND VALUE #( %tky        = ls_addr-%tky
                      %state_area = 'VALIDATE_ADDR' )
        TO reported-addr.

      CLEAR lv_text.
      lv_cep = condense( ls_addr-PostalCode ).
      lv_mun = condense( ls_addr-MunicipalityCode ).

      IF NOT matches( val = |{ ls_addr-AddrType }| pcre = `[A-Z]{2}` ).
        lv_text = |Tipo de endereço: use 2 letras (ex.: FI).|.
      ELSEIF NOT matches( val = |{ ls_addr-Country }| pcre = `[A-Z]{3}` ).
        lv_text = |País: use 3 letras (ex.: BRA).|.
      ELSEIF ls_addr-Country = 'BRA'.
        IF zcl_txo_region=>is_active_uf( ls_addr-Uf ) = abap_false.
          lv_text = |UF inválida ou inativa.|.
        ELSEIF lv_mun IS NOT INITIAL AND NOT matches( val = lv_mun pcre = `\d{7}` ).
          lv_text = |Município: informe 7 dígitos (IBGE).|.
        ELSEIF lv_mun IS NOT INITIAL AND zcl_txo_ibge=>problem( iv_uf = ls_addr-Uf iv_code = lv_mun ) IS NOT INITIAL.
          lv_text = zcl_txo_ibge=>problem( iv_uf = ls_addr-Uf iv_code = lv_mun ).
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_addr-%tky ) TO failed-addr.
        APPEND VALUE #( %tky        = ls_addr-%tky
                        %state_area = 'VALIDATE_ADDR'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-Uf = if_abap_behv=>mk-on )
          TO reported-addr.
      ELSEIF lv_cep IS NOT INITIAL AND NOT matches( val = lv_cep pcre = `\d{8}` ).
        " Alerta: não entra em failed, então não bloqueia o salvamento
        APPEND VALUE #( %tky        = ls_addr-%tky
                        %state_area = 'VALIDATE_ADDR'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-warning
                                        text     = |CEP em formato inválido (8 dígitos).| )
                        %element-PostalCode = if_abap_behv=>mk-on )
          TO reported-addr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateAddrValidity.
    " ORG-VAL-024: um endereço fiscal (tipo FI) por vigência no mesmo CNPJ.
    " ORG-VAL-025: vigência do endereço dentro da vigência do CNPJ pai.
    " Lê o pai e os endereços irmãos por EML (valem também os que estão em draft).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr
        FIELDS ( AddrType ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_addr)
      ENTITY Addr BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr
        FIELDS ( AddrType ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_addr INTO DATA(ls_addr).
      APPEND VALUE #( %tky        = ls_addr-%tky
                      %state_area = 'VALIDATE_ADDR_VALIDITY' )
        TO reported-addr.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_addr-ValidFrom iv_to = ls_addr-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_addr-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_addr-ValidFrom
                                            iv_to    = ls_addr-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSEIF ls_addr-AddrType = 'FI'.
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid  = <ls_parent>-CnpjUuid
                     AND AddrUuid <> ls_addr-AddrUuid
                     AND AddrType  = 'FI'
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_addr-ValidFrom
                                               iv_to1   = ls_addr-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_true.
                  lv_text = |Já existe endereço fiscal na vigência.|.
                  EXIT.
                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_addr-%tky ) TO failed-addr.
        APPEND VALUE #( %tky        = ls_addr-%tky
                        %state_area = 'VALIDATE_ADDR_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-addr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da tabela de endereços: cria o job de carga (ADDR).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'ADDR'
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
          TO reported-addr.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-addr.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-addr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Im DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Im RESULT result.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Im~SetInitialStatus.

    METHODS NormalizeIm FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Im~NormalizeIm.

    METHODS ValidateIm FOR VALIDATE ON SAVE
      IMPORTING keys FOR Im~ValidateIm.

    METHODS ValidateImValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Im~ValidateImValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Im~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Im RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Im~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Im~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Im~reject RESULT result.
ENDCLASS.


CLASS lhc_Im IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'IM' iv_uuid = <c>-ImUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Im UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-im.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-im.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'IM' iv_uuid = <c>-ImUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Im UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-im.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-im.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'IM' iv_uuid = <c>-ImUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Im UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-im.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-im.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Toda IM nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_im).

    DELETE lt_im WHERE Status IS NOT INITIAL.
    CHECK lt_im IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_im IN lt_im LET lv_st = zcl_txo_status=>initial( 'IM' ) IN
                      ( %tky   = ls_im-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD NormalizeIm.
    " IM em maiúsculas e sem . - / e espaços (máscara); código do município sem
    " espaços. Só grava quando algo muda (evita disparar a si mesma).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        FIELDS ( MunicipalityCode MunicipalReg )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_im).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\Im.
    DATA lv_code   TYPE c LENGTH 7.
    DATA lv_reg    TYPE c LENGTH 20.

    LOOP AT lt_im INTO DATA(ls_im).
      lv_code = condense( ls_im-MunicipalityCode ).
      lv_reg  = to_upper( replace( val = condense( ls_im-MunicipalReg ) pcre = `[.\-/ ]` with = `` occ = 0 ) ).

      IF lv_code <> ls_im-MunicipalityCode OR lv_reg <> ls_im-MunicipalReg.
        APPEND VALUE #( %tky             = ls_im-%tky
                        MunicipalityCode = lv_code
                        MunicipalReg     = lv_reg
                        %control         = VALUE #(
                          MunicipalityCode = COND #( WHEN lv_code <> ls_im-MunicipalityCode THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          MunicipalReg     = COND #( WHEN lv_reg  <> ls_im-MunicipalReg     THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateIm.
    " Código do município com 7 dígitos (IBGE) e IM obrigatória, só letras e
    " números. A lista oficial de municípios (CodeList IBGE) e o formato da IM por
    " município ainda não existem (a ET os deixa para carga inicial e para o Fiscal).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        FIELDS ( MunicipalityCode MunicipalReg )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_im).

    DATA lv_text TYPE string.
    DATA lv_code TYPE string.
    DATA lv_reg  TYPE string.

    LOOP AT lt_im INTO DATA(ls_im).
      APPEND VALUE #( %tky        = ls_im-%tky
                      %state_area = 'VALIDATE_IM' )
        TO reported-im.

      CLEAR lv_text.
      lv_code = condense( ls_im-MunicipalityCode ).
      lv_reg  = condense( ls_im-MunicipalReg ).

      IF NOT matches( val = lv_code pcre = `\d{7}` ).
        lv_text = |Código do município: informe 7 dígitos (IBGE).|.
      ELSEIF lv_reg IS INITIAL.
        lv_text = |IM obrigatória.|.
      ELSEIF zcl_txo_ibge=>im_problem( iv_municipality = lv_code iv_reg = lv_reg ) IS NOT INITIAL.
        lv_text = zcl_txo_ibge=>im_problem( iv_municipality = lv_code iv_reg = lv_reg ).
      ELSEIF NOT matches( val = lv_reg pcre = `[0-9A-Z]{1,20}` ).
        lv_text = |IM: use só letras e números.|.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_im-%tky ) TO failed-im.
        APPEND VALUE #( %tky        = ls_im-%tky
                        %state_area = 'VALIDATE_IM'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-MunicipalReg = if_abap_behv=>mk-on )
          TO reported-im.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateImValidity.
    " M-02: sem vigência sobreposta no mesmo município do mesmo CNPJ, e vigência da IM
    " dentro da vigência do CNPJ pai (ORG-VAL-020). Lê o pai e as IMs irmãs por EML
    " (valem também as que estão em draft).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im
        FIELDS ( MunicipalityCode ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_im)
      ENTITY Im BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im
        FIELDS ( MunicipalityCode ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_im INTO DATA(ls_im).
      APPEND VALUE #( %tky        = ls_im-%tky
                      %state_area = 'VALIDATE_IM_VALIDITY' )
        TO reported-im.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_im-ValidFrom iv_to = ls_im-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_im-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_im-ValidFrom
                                            iv_to    = ls_im-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSE.
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid         = <ls_parent>-CnpjUuid
                     AND ImUuid          <> ls_im-ImUuid
                     AND MunicipalityCode = ls_im-MunicipalityCode
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_im-ValidFrom
                                               iv_to1   = ls_im-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_true.
                  lv_text = |IM com vigência sobreposta no município.|.
                  EXIT.
                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_im-%tky ) TO failed-im.
        APPEND VALUE #( %tky        = ls_im-%tky
                        %state_area = 'VALIDATE_IM_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-im.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da tabela de IMs: cria o job de carga (IM).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'IM'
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
          TO reported-im.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-im.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-im.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Ie DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Ie~SetInitialStatus.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Ie RESULT result.

    METHODS NormalizeIe FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Ie~NormalizeIe.

    METHODS ValidateIe FOR VALIDATE ON SAVE
      IMPORTING keys FOR Ie~ValidateIe.

    METHODS ValidateIeValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Ie~ValidateIeValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Ie~UploadFile.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Ie RESULT result.
    METHODS ValidateIeDefault FOR VALIDATE ON SAVE
      IMPORTING keys FOR Ie~ValidateIeDefault.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Ie~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Ie~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Ie~reject RESULT result.
ENDCLASS.


CLASS lhc_Ie IMPLEMENTATION.

  METHOD requestApproval.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = zcl_txo_child_appr=>request( iv_entity = 'IE' iv_uuid = <c>-IeUuid
                                                   iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason ) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Ie UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = 'V' ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-ie.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-ie.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'APPROVE' iv_entity = 'IE' iv_uuid = <c>-IeUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Ie UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-ie.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-ie.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cur).
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      READ TABLE lt_cur ASSIGNING FIELD-SYMBOL(<c>) WITH KEY %tky = <k>-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      zcl_txo_child_appr=>decide( EXPORTING iv_op = 'REJECT' iv_entity = 'IE' iv_uuid = <c>-IeUuid
                                            iv_status = <c>-Status iv_reason = CONV #( <k>-%param-Reason )
                                  IMPORTING ev_text = DATA(lv_text) ev_target = DATA(lv_target) ).
      IF lv_text IS INITIAL.
        MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
          ENTITY Ie UPDATE FIELDS ( Status ) WITH VALUE #( ( %tky = <k>-%tky Status = CONV #( lv_target ) ) ).
      ELSE.
        APPEND VALUE #( %tky = <k>-%tky ) TO failed-ie.
        APPEND VALUE #( %tky = <k>-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error text = lv_text ) ) TO reported-ie.
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie FIELDS ( CnpjUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete = COND #( WHEN zcl_txo_del_guard=>child_reason( iv_cnpj_uuid = r-CnpjUuid iv_status = r-Status iv_draft = xsdbool( r-%is_draft = if_abap_behv=>mk-on ) ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD SetInitialStatus.
    " Toda IE nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_ie).

    DELETE lt_ie WHERE Status IS NOT INITIAL.
    CHECK lt_ie IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_ie IN lt_ie LET lv_st = zcl_txo_status=>initial( 'IE' ) IN
                      ( %tky   = ls_ie-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da tabela de IEs: cria o job de carga (IE).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'IE'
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
          TO reported-ie.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-ie.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-ie.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_global_authorizations.
    " PLACEHOLDER: libera a ação de upload. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD NormalizeIe.
    " UF em maiúsculas; IE em maiúsculas e sem . - / e espaços (máscara).
    " Só grava quando algo muda (evita disparar a si mesma).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        FIELDS ( Uf StateReg )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_ie).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_cnpj\\Ie.
    DATA lv_uf     TYPE c LENGTH 2.
    DATA lv_reg    TYPE c LENGTH 20.

    LOOP AT lt_ie INTO DATA(ls_ie).
      lv_uf  = to_upper( condense( ls_ie-Uf ) ).
      lv_reg = to_upper( replace( val = condense( ls_ie-StateReg ) pcre = `[.\-/ ]` with = `` occ = 0 ) ).

      IF lv_uf <> ls_ie-Uf OR lv_reg <> ls_ie-StateReg.
        APPEND VALUE #( %tky     = ls_ie-%tky
                        Uf       = lv_uf
                        StateReg = lv_reg
                        %control = VALUE #(
                          Uf       = COND #( WHEN lv_uf  <> ls_ie-Uf       THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                          StateReg = COND #( WHEN lv_reg <> ls_ie-StateReg THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off ) ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateIe.
    " CNPJ pai de cada IE (precisa do número para resolver o parâmetro ALLOW_IE_EXEMPT)
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie BY \_Cnpj
        FIELDS ( Cnpj )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_exm_par)
      LINK DATA(lt_exm_link).

    " ORG-VAL-011: UF válida. ORG-VAL-012 (parcial): IE obrigatória, ou marcada como
    " isenta. O formato da IE por UF e o parâmetro ALLOW_IE_EXEMPT dependem do
    " Fiscal (a ET os deixa em aberto): aqui só se confere letras/números.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        FIELDS ( Uf StateReg IsExempt ValidFrom )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_ie).

    DATA lv_text TYPE string.
    DATA lv_reg  TYPE string.

    LOOP AT lt_ie INTO DATA(ls_ie).
      APPEND VALUE #( %tky        = ls_ie-%tky
                      %state_area = 'VALIDATE_IE' )
        TO reported-ie.

      CLEAR lv_text.
      lv_reg = condense( ls_ie-StateReg ).

      IF zcl_txo_ibge=>ie_problem( iv_uf = ls_ie-Uf iv_reg = lv_reg ) IS NOT INITIAL
         AND zcl_txo_region=>is_active_uf( ls_ie-Uf ) = abap_true
         AND ls_ie-IsExempt IS INITIAL.
        lv_text = zcl_txo_ibge=>ie_problem( iv_uf = ls_ie-Uf iv_reg = lv_reg ).
      ELSEIF zcl_txo_region=>is_active_uf( ls_ie-Uf ) = abap_false.
        lv_text = |UF inválida ou inativa.|.
      ELSEIF ls_ie-IsExempt IS NOT INITIAL AND ls_ie-IsExempt <> 'X'.
        lv_text = |Isento: use X ou deixe vazio.|.
      ELSEIF ls_ie-IsExempt = 'X'.
        IF lv_reg IS NOT INITIAL.
          lv_text = |IE isenta: deixe o número da IE vazio.|.
        ELSE.
          " ORG-VAL-012: IE isenta só se o parâmetro ALLOW_IE_EXEMPT permitir.
          " Vale o escopo mais específico (IE > CNPJ > RAIZ > GLOBAL); sem parâmetro, não permite.
          ASSIGN lt_exm_link[ KEY id source-%tky = ls_ie-%tky ] TO FIELD-SYMBOL(<ls_exm_link>).
          IF sy-subrc = 0.
            ASSIGN lt_exm_par[ KEY id %tky = <ls_exm_link>-target-%tky ] TO FIELD-SYMBOL(<ls_exm_par>).
            IF sy-subrc = 0
               AND zcl_txo_param_resolver=>get_boolean( iv_code = 'ALLOW_IE_EXEMPT'
                                                        iv_cnpj = <ls_exm_par>-Cnpj
                                                        iv_uf   = ls_ie-Uf
                                                        iv_date = ls_ie-ValidFrom ) = abap_false.
              lv_text = |IE isenta não permitida (ALLOW_IE_EXEMPT).|.
            ENDIF.
          ENDIF.
        ENDIF.
      ELSEIF lv_reg IS INITIAL.
        lv_text = |IE obrigatória: informe ou marque isento.|.
      ELSEIF NOT matches( val = lv_reg pcre = `[0-9A-Z]{1,20}` ).
        lv_text = |IE: use só letras e números.|.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_ie-%tky ) TO failed-ie.
        APPEND VALUE #( %tky        = ls_ie-%tky
                        %state_area = 'VALIDATE_IE'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-StateReg = if_abap_behv=>mk-on )
          TO reported-ie.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateIeDefault.
    " ORG-VAL-015 (Fiscal, item 16): uma IE padrão por CNPJ + UF + vigência; encerrada ou inativa
    " não pode ser padrão; várias IEs vigentes na UF exigem exatamente uma padrão.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        FIELDS ( Uf IsDefault FiscalProfile ValidFrom ValidTo Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_ie)
      ENTITY Ie BY \_Cnpj
        FIELDS ( CnpjUuid )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie
        FIELDS ( Uf IsDefault FiscalProfile ValidFrom ValidTo Status )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_ie INTO DATA(ls_ie).
      APPEND VALUE #( %tky        = ls_ie-%tky
                      %state_area = 'VALIDATE_IE_DEFAULT' )
        TO reported-ie.

      CLEAR lv_text.

      IF ls_ie-IsDefault IS NOT INITIAL AND ls_ie-IsDefault <> 'X'.
        lv_text = |Padrão: use X ou deixe vazio.|.
      ELSEIF ls_ie-IsDefault = 'X' AND ls_ie-ValidTo IS NOT INITIAL
         AND ls_ie-ValidTo < cl_abap_context_info=>get_system_date( ).
        lv_text = |IE encerrada não pode ser padrão.|.
      ELSEIF ls_ie-IsDefault = 'X' AND ( ls_ie-Status = 'I' OR ls_ie-Status = 'S' OR ls_ie-Status = 'R' ).
        lv_text = |IE inativa não pode ser padrão.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_ie-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            LOOP AT lt_sib INTO DATA(ls_sib)
                 WHERE CnpjUuid = <ls_parent>-CnpjUuid
                   AND IeUuid  <> ls_ie-IeUuid
                   AND Uf       = ls_ie-Uf
                   AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
              IF zcl_txo_validity=>overlaps( iv_from1 = ls_ie-ValidFrom
                                             iv_to1   = ls_ie-ValidTo
                                             iv_from2 = ls_sib-ValidFrom
                                             iv_to2   = ls_sib-ValidTo ) = abap_false.
                CONTINUE.
              ENDIF.
              IF ls_ie-IsDefault = 'X' AND ls_sib-IsDefault = 'X'.
                lv_text = |Já existe IE padrão neste contexto.|.
                EXIT.
              ELSEIF ls_ie-IsDefault <> 'X' AND ls_sib-IsDefault <> 'X'.
                lv_text = |Defina qual é a IE padrão da UF.|.
                EXIT.
              ENDIF.
            ENDLOOP.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_ie-%tky ) TO failed-ie.
        APPEND VALUE #( %tky        = ls_ie-%tky
                        %state_area = 'VALIDATE_IE_DEFAULT'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-IsDefault = if_abap_behv=>mk-on )
          TO reported-ie.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateIeValidity.
    " ORG-VAL-014: sem vigência sobreposta na mesma UF do mesmo CNPJ (ORG-VAL-013).
    " ORG-VAL-020: vigência da IE dentro da vigência do CNPJ pai.
    " Lê o pai e as IEs irmãs por EML (valem também as que estão em draft).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie
        FIELDS ( Uf ValidFrom ValidTo FiscalProfile )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_ie)
      ENTITY Ie BY \_Cnpj
        FIELDS ( ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parent)
      LINK DATA(lt_link).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie
        FIELDS ( Uf ValidFrom ValidTo Status FiscalProfile )
        WITH CORRESPONDING #( lt_parent )
      RESULT DATA(lt_sib).

    DATA lv_text TYPE string.

    LOOP AT lt_ie INTO DATA(ls_ie).
      APPEND VALUE #( %tky        = ls_ie-%tky
                      %state_area = 'VALIDATE_IE_VALIDITY' )
        TO reported-ie.

      CLEAR lv_text.

      IF zcl_txo_validity=>is_valid_range( iv_from = ls_ie-ValidFrom iv_to = ls_ie-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        ASSIGN lt_link[ KEY id source-%tky = ls_ie-%tky ] TO FIELD-SYMBOL(<ls_link>).
        IF sy-subrc = 0.
          ASSIGN lt_parent[ KEY id %tky = <ls_link>-target-%tky ] TO FIELD-SYMBOL(<ls_parent>).
          IF sy-subrc = 0.
            IF zcl_txo_validity=>is_inside( iv_from  = ls_ie-ValidFrom
                                            iv_to    = ls_ie-ValidTo
                                            iv_pfrom = <ls_parent>-ValidFrom
                                            iv_pto   = <ls_parent>-ValidTo ) = abap_false.
              lv_text = |Vigência fora da vigência do CNPJ.|.
            ELSE.
              LOOP AT lt_sib INTO DATA(ls_sib)
                   WHERE CnpjUuid = <ls_parent>-CnpjUuid
                     AND IeUuid  <> ls_ie-IeUuid
                     AND Uf = ls_ie-Uf AND FiscalProfile = ls_ie-FiscalProfile
                     AND ( Status = 'N' OR Status = 'V' OR Status = 'A' ).
                IF zcl_txo_validity=>overlaps( iv_from1 = ls_ie-ValidFrom
                                               iv_to1   = ls_ie-ValidTo
                                               iv_from2 = ls_sib-ValidFrom
                                               iv_to2   = ls_sib-ValidTo ) = abap_true.
                  lv_text = |IE com vigência sobreposta na mesma UF.|.
                  EXIT.
                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_ie-%tky ) TO failed-ie.
        APPEND VALUE #( %tky        = ls_ie-%tky
                        %state_area = 'VALIDATE_IE_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-ie.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Cnpj DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Cnpj RESULT result.

    TYPES: BEGIN OF ty_req,
             cnpj_uuid TYPE sysuuid_x16,
             reason    TYPE c LENGTH 500,
             new_cnpj  TYPE c LENGTH 14,
             new_from  TYPE d,
           END OF ty_req,
           ty_reqs TYPE STANDARD TABLE OF ty_req WITH EMPTY KEY,
           BEGIN OF ty_res,
             cnpj_uuid TYPE sysuuid_x16,
             text      TYPE string,
           END OF ty_res,
           ty_ress TYPE STANDARD TABLE OF ty_res WITH EMPTY KEY,
           BEGIN OF ty_pl,
             from_status TYPE string,
             to_status   TYPE string,
             old_cnpj    TYPE string,
             new_cnpj    TYPE string,
             new_from    TYPE string,
             old_uuid    TYPE string,
           END OF ty_pl.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Cnpj RESULT result.
    METHODS requestApproval FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~requestApproval RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~reject RESULT result.
    METHODS approveL1 FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~approveL1 RESULT result.
    METHODS inactivate FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~inactivate RESULT result.
    METHODS reactivate FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~reactivate RESULT result.
    METHODS correctCnpj FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~correctCnpj RESULT result.
    METHODS newVersion FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~newVersion RESULT result.
    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~Atualizar.
    METHODS copy_version
      IMPORTING iv_old         TYPE sysuuid_x16
                iv_from        TYPE d
                iv_reason      TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS activate_new_children
      IMPORTING iv_uuid TYPE sysuuid_x16.
    METHODS set_children_status
      IMPORTING iv_uuid   TYPE sysuuid_x16
                iv_status TYPE clike.
    METHODS child_to
      IMPORTING iv_child_to  TYPE d
                iv_parent_to TYPE d
      RETURNING VALUE(rv_to) TYPE d.
    METHODS trim_children
      IMPORTING iv_uuid TYPE sysuuid_x16
                iv_to   TYPE d.

    METHODS run
      IMPORTING iv_op          TYPE string
                it_reqs        TYPE ty_reqs
      RETURNING VALUE(rt_res)  TYPE ty_ress.
    METHODS create_approval
      IMPORTING iv_uuid      TYPE sysuuid_x16
                iv_type      TYPE string
                iv_reason    TYPE string
                iv_from      TYPE string
                iv_to        TYPE string
                iv_payload   TYPE string OPTIONAL
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
    METHODS set_status
      IMPORTING iv_uuid   TYPE sysuuid_x16
                iv_status TYPE clike.
    METHODS close_children
      IMPORTING iv_uuid TYPE sysuuid_x16.
    METHODS new_to
      IMPORTING iv_from      TYPE d
                iv_to        TYPE d
      RETURNING VALUE(rv_to) TYPE d.

    METHODS SetInitialStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Cnpj~SetInitialStatus.

    METHODS DeriveFromCnpj FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Cnpj~DeriveFromCnpj.

    METHODS ValidateCnpj FOR VALIDATE ON SAVE
      IMPORTING keys FOR Cnpj~ValidateCnpj.

    METHODS ValidateCrt FOR VALIDATE ON SAVE
      IMPORTING keys FOR Cnpj~ValidateCrt.

    METHODS ValidateRootLink FOR VALIDATE ON SAVE
      IMPORTING keys FOR Cnpj~ValidateRootLink.

    METHODS ValidateValidity FOR VALIDATE ON SAVE
      IMPORTING keys FOR Cnpj~ValidateValidity.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Cnpj~UploadFile.
ENDCLASS.


CLASS lhc_Cnpj IMPLEMENTATION.

  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'CNPJ' iv_uuid = r-CnpjUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-requestApproval = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'N'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve         = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject          = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-inactivate      = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'A'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approveL1       = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-Edit            = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'V'
                                          THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled )
        %action-newVersion      = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'A'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-correctCnpj     = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND ( r-Status = 'N' OR r-Status = 'A' )
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reactivate      = COND #( WHEN r-%is_draft = if_abap_behv=>mk-off AND r-Status = 'I'
                                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD new_to.
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    rv_to = COND #( WHEN iv_from > lv_today THEN iv_from ELSE lv_today ).
    IF iv_to IS NOT INITIAL AND iv_to < rv_to.
      rv_to = iv_to.
    ENDIF.
  ENDMETHOD.


  METHOD set_status.
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj UPDATE FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off Status = iv_status ) ).
  ENDMETHOD.


  METHOD create_approval.
    MODIFY ENTITIES OF zr_txo_approval
      ENTITY Approval
        CREATE FIELDS ( ObjectType ObjectUuid ChangeType Reason RequestedBy RequestedAt Status PayloadJson )
        WITH VALUE #( ( %cid        = |A{ iv_uuid }|
                        ObjectType  = `CNPJ`
                        ObjectUuid  = iv_uuid
                        ChangeType  = iv_type
                        Reason      = iv_reason
                        RequestedBy = sy-uname
                        RequestedAt = utclong_current( )
                        Status      = `P`
                        PayloadJson = COND #( WHEN iv_payload IS NOT INITIAL THEN iv_payload
                                              ELSE |\{"from_status":"{ iv_from }","to_status":"{ iv_to }"\}| ) ) )
      MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
    rv_ok = xsdbool( ls_m-approval IS NOT INITIAL AND ls_f-approval IS INITIAL ).
  ENDMETHOD.


  METHOD close_children.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_ie).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x1 IN lt_ie WHERE ( Status <> 'I' )
                    ( %tky = x1-%tky ValidTo = new_to( iv_from = x1-ValidFrom iv_to = x1-ValidTo ) Status = 'I' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_im).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x2 IN lt_im WHERE ( Status <> 'I' )
                    ( %tky = x2-%tky ValidTo = new_to( iv_from = x2-ValidFrom iv_to = x2-ValidTo ) Status = 'I' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_addr).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x3 IN lt_addr WHERE ( Status <> 'I' )
                    ( %tky = x3-%tky ValidTo = new_to( iv_from = x3-ValidFrom iv_to = x3-ValidTo ) Status = 'I' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_sig).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x4 IN lt_sig WHERE ( Status <> 'I' )
                    ( %tky = x4-%tky ValidTo = new_to( iv_from = x4-ValidFrom iv_to = x4-ValidTo ) Status = 'I' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_map).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x5 IN lt_map WHERE ( Status <> 'I' )
                    ( %tky = x5-%tky ValidTo = new_to( iv_from = x5-ValidFrom iv_to = x5-ValidTo ) Status = 'I' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_AccLink FIELDS ( ValidFrom ValidTo Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_acc).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink UPDATE FIELDS ( ValidTo Status )
      WITH VALUE #( FOR x6 IN lt_acc WHERE ( Status <> 'I' )
                    ( %tky = x6-%tky ValidTo = new_to( iv_from = x6-ValidFrom iv_to = x6-ValidTo ) Status = 'I' ) ).
  ENDMETHOD.


  METHOD run.
    DATA lv_text   TYPE string.
    DATA lv_reason TYPE string.
    DATA lv_ok     TYPE abap_boolean.
    DATA lv_cnt    TYPE i.
    DATA lv_target TYPE string.
    DATA lv_init   TYPE d.
    DATA ls_pl     TYPE ty_pl.

    LOOP AT it_reqs INTO DATA(ls_req).
      CLEAR: lv_text, lv_reason, ls_pl, lv_target.
      lv_reason = condense( CONV string( ls_req-reason ) ).

      READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj FIELDS ( Cnpj CnpjRoot Status ValidFrom ValidTo )
        WITH VALUE #( ( CnpjUuid = ls_req-cnpj_uuid %is_draft = if_abap_behv=>mk-off ) )
        RESULT DATA(lt_c).

      IF lt_c IS INITIAL.
        lv_text = `CNPJ não encontrado ou em rascunho.`.
      ELSE.
        DATA(ls_c)    = lt_c[ 1 ].
        DATA(lv_root) = CONV string( ls_c-CnpjRoot ).

        CASE iv_op.

          WHEN 'REQUEST'.
            IF ls_c-Status <> 'N'.
              lv_text = `Só CNPJ Novo pode ir para aprovação.`.
            ELSEIF zcl_txo_preact=>cnpj( ls_c-CnpjUuid ) IS NOT INITIAL.
              lv_text = zcl_txo_preact=>cnpj( ls_c-CnpjUuid ).
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_ok = create_approval( iv_uuid = ls_c-CnpjUuid iv_type = `ACTIVATE` iv_reason = lv_reason
                                       iv_from = `N` iv_to = `A` ).
              IF lv_ok = abap_true.
                set_status( iv_uuid = ls_c-CnpjUuid iv_status = 'V' ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'INACTIVATE'.
            IF ls_c-Status <> 'A'.
              lv_text = `Só CNPJ Ativo pode ser inativado.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_ok = create_approval( iv_uuid = ls_c-CnpjUuid iv_type = `INACTIVATE` iv_reason = lv_reason
                                       iv_from = `A` iv_to = `I` ).
              IF lv_ok = abap_true.
                set_status( iv_uuid = ls_c-CnpjUuid iv_status = 'V' ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'NEWVERSION'.
            IF ls_c-Status <> 'A'.
              lv_text = `Só CNPJ Ativo pode ter nova versão.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF ls_req-new_from IS INITIAL.
              lv_text = `Informe o início da nova versão.`.
            ELSEIF ls_req-new_from <= ls_c-ValidFrom.
              lv_text = `Início deve ser após a vigência atual.`.
            ELSEIF ls_c-ValidTo IS NOT INITIAL AND ls_req-new_from > ls_c-ValidTo.
              lv_text = `Início fora da vigência atual.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_text = copy_version( iv_old = ls_c-CnpjUuid iv_from = ls_req-new_from iv_reason = lv_reason ).
            ENDIF.

          WHEN 'NEWVERSION_OLD'.
            IF ls_c-Status <> 'A'.
              lv_text = `Só CNPJ Ativo pode encerrar a versão.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF ls_req-new_from IS INITIAL.
              lv_text = `Informe o início da nova versão.`.
            ELSEIF ls_req-new_from <= ls_c-ValidFrom.
              lv_text = `Início deve ser após a vigência atual.`.
            ELSEIF ls_c-ValidTo IS NOT INITIAL AND ls_req-new_from > ls_c-ValidTo.
              lv_text = `Início fora da vigência atual.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              lv_ok = create_approval( iv_uuid = ls_c-CnpjUuid iv_type = `RETRO_VALIDITY` iv_reason = lv_reason
                                       iv_from = `A` iv_to = `A`
                                       iv_payload = |\{"from_status":"A","to_status":"A","new_from":"{ ls_req-new_from DATE = RAW }"\}| ).
              IF lv_ok = abap_true.
                set_status( iv_uuid = ls_c-CnpjUuid iv_status = 'V' ).
              ELSE.
                lv_text = `Falha ao registrar a solicitação.`.
              ENDIF.
            ENDIF.

          WHEN 'CORRECT'.
            DATA(lv_new) = to_upper( condense( CONV string( ls_req-new_cnpj ) ) ).
            DATA lv_new14 TYPE c LENGTH 14.
            lv_new14 = lv_new.
            DATA lv_root8 TYPE c LENGTH 8.
            DATA lv_rcnt  TYPE i.
            IF strlen( lv_new ) >= 8.
              lv_root8 = substring( val = lv_new off = 0 len = 8 ).
              SELECT COUNT( * ) FROM ztxo_root
                WHERE root_cnpj = @lv_root8 AND ( status = 'N' OR status = 'V' OR status = 'A' )
                INTO @lv_rcnt.
            ENDIF.
            IF ls_c-Status <> 'N' AND ls_c-Status <> 'A'.
              lv_text = `Só CNPJ Novo ou Ativo pode ser corrigido.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF zcl_txo_cnpj=>is_valid( lv_new ) = abap_false.
              lv_text = `CNPJ novo inválido (formato ou dígito).`.
            ELSEIF substring( val = lv_new off = 0 len = 8 ) <> ls_c-CnpjRoot AND lv_rcnt = 0.
              lv_text = `Raiz do novo CNPJ não cadastrada.`.
            ELSEIF lv_new = ls_c-Cnpj.
              lv_text = `O CNPJ novo é igual ao atual.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              SELECT COUNT( * ) FROM ztxo_cnpj
                WHERE cnpj = @lv_new14 AND status IN ( 'N', 'V', 'A' )
                INTO @lv_cnt.
              IF lv_cnt > 0.
                lv_text = `Esse CNPJ já está cadastrado.`.
              ELSE.
                lv_ok = create_approval( iv_uuid = ls_c-CnpjUuid iv_type = COND string( WHEN lv_root8 <> ls_c-CnpjRoot THEN `ROOT_CHANGE` ELSE `CNPJ_CHANGE` ) iv_reason = lv_reason
                                         iv_from = CONV string( ls_c-Status ) iv_to = CONV string( ls_c-Status )
                                         iv_payload = |\{"from_status":"{ ls_c-Status }","to_status":"{ ls_c-Status }","old_cnpj":"{ ls_c-Cnpj }","new_cnpj":"{ lv_new }"\}| ).
                IF lv_ok = abap_true.
                  set_status( iv_uuid = ls_c-CnpjUuid iv_status = 'V' ).
                ELSE.
                  lv_text = `Falha ao registrar a solicitação.`.
                ENDIF.
              ENDIF.
            ENDIF.

          WHEN 'REACTIVATE'.
            IF ls_c-Status <> 'I'.
              lv_text = `Só CNPJ Inativo pode ser reativado.`.
            ELSEIF lv_reason IS INITIAL.
              lv_text = `Informe o motivo.`.
            ELSEIF zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change iv_root = lv_root ) = abap_false.
              lv_text = `Sem autorização para esta ação.`.
            ELSE.
              DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_c-ValidTo ).
              SELECT COUNT( * )
                FROM ztxo_cnpj
                WHERE cnpj       =  @ls_c-Cnpj
                  AND cnpj_uuid  <> @ls_c-CnpjUuid
                  AND status     IN ( 'N', 'V', 'A' )
                  AND valid_from <= @lv_to_eff
                  AND ( valid_to = @lv_init OR valid_to >= @ls_c-ValidFrom )
                INTO @lv_cnt.
              IF lv_cnt > 0.
                lv_text = `Já existe CNPJ ativo na vigência.`.
              ELSE.
                set_status( iv_uuid = ls_c-CnpjUuid iv_status = 'A' ).
              ENDIF.
            ENDIF.

          WHEN 'APPROVEL1'.
            IF ls_c-Status <> 'V'.
              lv_text = `CNPJ não está pendente de aprovação.`.
            ELSE.
              lv_text = zcl_txo_appr_lvl=>record_level1( iv_object_type = 'CNPJ'
                                                         iv_object_uuid = ls_c-CnpjUuid
                                                         iv_root = lv_root ).
            ENDIF.

          WHEN 'APPROVE' OR 'REJECT'.
            IF ls_c-Status <> 'V'.
              lv_text = `CNPJ não está pendente de aprovação.`.
            ELSE.
              SELECT appr_uuid, requested_by, change_type, payload_json
                FROM ztxo_approval
                WHERE object_type = 'CNPJ'
                  AND object_uuid = @ls_c-CnpjUuid
                  AND status      = 'P'
                ORDER BY requested_at DESCENDING
                INTO @DATA(ls_ap) UP TO 1 ROWS.
              ENDSELECT.
              IF sy-subrc <> 0.
                lv_text = `Sem solicitação pendente.`.
              ELSEIF ls_ap-requested_by = sy-uname.
                lv_text = `Quem solicitou não pode decidir (SoD).`.
              ELSEIF zcl_txo_auth=>check_org( iv_actvt = '43' iv_root = lv_root ) = abap_false.
                lv_text = `Sem autorização para aprovar.`.
              ELSEIF iv_op = 'APPROVE' AND ls_ap-change_type = 'ACTIVATE'
                 AND zcl_txo_appr_lvl=>level2_problem( iv_payload = ls_ap-payload_json iv_requested_by = ls_ap-requested_by iv_root = lv_root ) IS NOT INITIAL.
                lv_text = zcl_txo_appr_lvl=>level2_problem( iv_payload = ls_ap-payload_json iv_requested_by = ls_ap-requested_by iv_root = lv_root ).
              ELSEIF iv_op = 'REJECT' AND lv_reason IS INITIAL.
                lv_text = `Informe o comentário da rejeição.`.
              ELSE.
                xco_cp_json=>data->from_string( ls_ap-payload_json )->write_to( REF #( ls_pl ) ).
                IF iv_op = 'APPROVE'.
                  lv_target = COND #( WHEN ls_pl-to_status IS NOT INITIAL THEN ls_pl-to_status ELSE `A` ).
                ELSE.
                  lv_target = COND #( WHEN ls_pl-from_status IS NOT INITIAL THEN ls_pl-from_status ELSE `N` ).
                ENDIF.
                set_status( iv_uuid = ls_c-CnpjUuid iv_status = lv_target ).
                 IF iv_op = 'APPROVE' AND ls_ap-change_type = 'ACTIVATE'.
                   activate_new_children( ls_c-CnpjUuid ).
                 ENDIF.
                IF iv_op = 'APPROVE' AND ( ls_ap-change_type = 'CNPJ_CHANGE' OR ls_ap-change_type = 'ROOT_CHANGE' ) AND ls_pl-new_cnpj IS NOT INITIAL.
                  MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
                    ENTITY Cnpj UPDATE FIELDS ( Cnpj )
                    WITH VALUE #( ( CnpjUuid = ls_c-CnpjUuid %is_draft = if_abap_behv=>mk-off Cnpj = ls_pl-new_cnpj ) ).
                ENDIF.
                IF iv_op = 'APPROVE' AND ls_ap-change_type = 'RETRO_VALIDITY' AND ls_pl-new_from IS NOT INITIAL AND ls_pl-old_uuid IS INITIAL.
                  DATA(lv_nf) = CONV d( ls_pl-new_from ).
                  DATA(lv_nt) = CONV d( lv_nf - 1 ).
                  MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
                    ENTITY Cnpj UPDATE FIELDS ( ValidTo )
                    WITH VALUE #( ( CnpjUuid = ls_c-CnpjUuid %is_draft = if_abap_behv=>mk-off ValidTo = lv_nt ) ).
                  trim_children( iv_uuid = ls_c-CnpjUuid iv_to = lv_nt ).
                ENDIF.
                IF ls_ap-change_type = 'RETRO_VALIDITY' AND ls_pl-old_uuid IS NOT INITIAL.
                  set_children_status( iv_uuid = ls_c-CnpjUuid iv_status = lv_target ).
                  IF iv_op = 'APPROVE'.
                    DATA(lv_old) = CONV sysuuid_x16( ls_pl-old_uuid ).
                    DATA(lv_nfv) = CONV d( ls_pl-new_from ).
                    DATA(lv_ntv) = CONV d( lv_nfv - 1 ).
                    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
                      ENTITY Cnpj UPDATE FIELDS ( ValidTo Status )
                      WITH VALUE #( ( CnpjUuid = lv_old %is_draft = if_abap_behv=>mk-off ValidTo = lv_ntv Status = 'S' ) ).
                    trim_children( iv_uuid = lv_old iv_to = lv_ntv ).
                  ENDIF.
                ENDIF.
                IF iv_op = 'APPROVE' AND ls_ap-change_type = 'INACTIVATE'.
                  close_children( ls_c-CnpjUuid ).
                ENDIF.
                MODIFY ENTITIES OF zr_txo_approval
                  ENTITY Approval
                    UPDATE FIELDS ( DecidedBy DecidedAt DecisionComment Status )
                    WITH VALUE #( ( ApprUuid        = ls_ap-appr_uuid
                                    DecidedBy       = sy-uname
                                    DecidedAt       = utclong_current( )
                                    DecisionComment = lv_reason
                                    Status          = COND #( WHEN iv_op = 'APPROVE' THEN 'A' ELSE 'R' ) ) )
                  FAILED DATA(ls_f) REPORTED DATA(ls_r).
                IF ls_f-approval IS NOT INITIAL.
                  lv_text = `Falha ao registrar a decisão.`.
                ENDIF.
              ENDIF.
            ENDIF.

        ENDCASE.
      ENDIF.

      APPEND VALUE #( cnpj_uuid = ls_req-cnpj_uuid text = lv_text ) TO rt_res.
    ENDLOOP.
  ENDMETHOD.


  METHOD requestApproval.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REQUEST` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD approve.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `APPROVE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD reject.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REJECT` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD inactivate.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `INACTIVATE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD child_to.
    IF iv_parent_to IS INITIAL.
      rv_to = iv_child_to.
    ELSEIF iv_child_to IS INITIAL OR iv_child_to > iv_parent_to.
      rv_to = iv_parent_to.
    ELSE.
      rv_to = iv_child_to.
    ENDIF.
  ENDMETHOD.


  METHOD activate_new_children.
    " Fiscal, item 9: a aprovação do CNPJ abrange os filhos fiscais ainda novos (pacote).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_ie).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z1 IN lt_ie WHERE ( Status = 'N' ) ( %tky = z1-%tky Status = 'A' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_im).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z2 IN lt_im WHERE ( Status = 'N' ) ( %tky = z2-%tky Status = 'A' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_addr).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z3 IN lt_addr WHERE ( Status = 'N' ) ( %tky = z3-%tky Status = 'A' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_sig).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z4 IN lt_sig WHERE ( Status = 'N' ) ( %tky = z4-%tky Status = 'A' ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_map).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z5 IN lt_map WHERE ( Status = 'N' ) ( %tky = z5-%tky Status = 'A' ) ).
  ENDMETHOD.


  METHOD approveL1.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `APPROVEL1` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD set_children_status.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_ie).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z1 IN lt_ie WHERE ( Status = 'V' ) ( %tky = z1-%tky Status = iv_status ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_im).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z2 IN lt_im WHERE ( Status = 'V' ) ( %tky = z2-%tky Status = iv_status ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_addr).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z3 IN lt_addr WHERE ( Status = 'V' ) ( %tky = z3-%tky Status = iv_status ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_sig).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z4 IN lt_sig WHERE ( Status = 'V' ) ( %tky = z4-%tky Status = iv_status ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_map).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z5 IN lt_map WHERE ( Status = 'V' ) ( %tky = z5-%tky Status = iv_status ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_AccLink FIELDS ( Status )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_acc).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink UPDATE FIELDS ( Status )
      WITH VALUE #( FOR z6 IN lt_acc WHERE ( Status = 'V' ) ( %tky = z6-%tky Status = iv_status ) ).
  ENDMETHOD.


  METHOD copy_version.
    DATA lv_pend   TYPE i.
    DATA lv_cnpj14 TYPE c LENGTH 14.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_c).
    IF lt_c IS INITIAL.
      rv_text = `CNPJ não encontrado.`.
      RETURN.
    ENDIF.
    DATA(ls_c) = lt_c[ 1 ].

    lv_cnpj14 = ls_c-Cnpj.
    SELECT COUNT( * ) FROM ztxo_cnpj WHERE cnpj = @lv_cnpj14 AND status = 'V' INTO @lv_pend.
    IF lv_pend > 0.
      rv_text = `Há versão pendente deste CNPJ.`.
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        CREATE FIELDS ( Cnpj LegalName TradeName Uf MunicipalityCode CnaeMain LegalNature
                        TaxRegime Crt FiscalEmail ValidFrom ValidTo Status )
        WITH VALUE #( ( %cid             = `NEWVER`
                        %is_draft        = if_abap_behv=>mk-off
                        Cnpj             = ls_c-Cnpj
                        LegalName        = ls_c-LegalName
                        TradeName        = ls_c-TradeName
                        Uf               = ls_c-Uf
                        MunicipalityCode = ls_c-MunicipalityCode
                        CnaeMain         = ls_c-CnaeMain
                        LegalNature      = ls_c-LegalNature
                        TaxRegime        = ls_c-TaxRegime
                        Crt              = ls_c-Crt
                        FiscalEmail      = ls_c-FiscalEmail
                        ValidFrom        = iv_from
                        ValidTo          = ls_c-ValidTo
                        Status           = 'V' ) )
      MAPPED DATA(ls_m) FAILED DATA(ls_f) REPORTED DATA(ls_r).
    IF ls_m-cnpj IS INITIAL OR ls_f-cnpj IS NOT INITIAL.
      rv_text = `Falha ao criar a nova versão.`.
      RETURN.
    ENDIF.
    DATA(lv_new) = ls_m-cnpj[ 1 ]-CnpjUuid.

    " Filhos vigentes a partir do novo início (copiados com status V, junto com o CNPJ)
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_ie).
    DELETE lt_ie WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_ie WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_ie IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_Ie FIELDS ( Uf StateReg IsExempt FiscalProfile IsDefault ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x1 IN lt_ie INDEX INTO i1
                                               ( %cid          = |IE{ i1 }|
                                                 %is_draft     = if_abap_behv=>mk-off
                                                 Uf            = x1-Uf
                                                 StateReg      = x1-StateReg
                                                 IsExempt      = x1-IsExempt
                                                 FiscalProfile = x1-FiscalProfile
                                                  IsDefault     = x1-IsDefault
                                                 ValidFrom     = COND #( WHEN x1-ValidFrom < iv_from THEN iv_from ELSE x1-ValidFrom )
                                                 ValidTo       = child_to( iv_child_to = x1-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status        = 'V' ) ) ) )
        MAPPED DATA(ls_m1) FAILED DATA(ls_f1) REPORTED DATA(ls_r1).
    ENDIF.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_im).
    DELETE lt_im WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_im WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_im IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_Im FIELDS ( MunicipalityCode MunicipalReg ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x2 IN lt_im INDEX INTO i2
                                               ( %cid             = |IM{ i2 }|
                                                 %is_draft        = if_abap_behv=>mk-off
                                                 MunicipalityCode = x2-MunicipalityCode
                                                 MunicipalReg     = x2-MunicipalReg
                                                 ValidFrom        = COND #( WHEN x2-ValidFrom < iv_from THEN iv_from ELSE x2-ValidFrom )
                                                 ValidTo          = child_to( iv_child_to = x2-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status           = 'V' ) ) ) )
        MAPPED DATA(ls_m2) FAILED DATA(ls_f2) REPORTED DATA(ls_r2).
    ENDIF.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_addr).
    DELETE lt_addr WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_addr WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_addr IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_Addr FIELDS ( AddrType Country Uf MunicipalityCode City District Street HouseNo
                                    Complement PostalCode ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x3 IN lt_addr INDEX INTO i3
                                               ( %cid             = |AD{ i3 }|
                                                 %is_draft        = if_abap_behv=>mk-off
                                                 AddrType         = x3-AddrType
                                                 Country          = x3-Country
                                                 Uf               = x3-Uf
                                                 MunicipalityCode = x3-MunicipalityCode
                                                 City             = x3-City
                                                 District         = x3-District
                                                 Street           = x3-Street
                                                 HouseNo          = x3-HouseNo
                                                 Complement       = x3-Complement
                                                 PostalCode       = x3-PostalCode
                                                 ValidFrom        = COND #( WHEN x3-ValidFrom < iv_from THEN iv_from ELSE x3-ValidFrom )
                                                 ValidTo          = child_to( iv_child_to = x3-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status           = 'V' ) ) ) )
        MAPPED DATA(ls_m3) FAILED DATA(ls_f3) REPORTED DATA(ls_r3).
    ENDIF.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_sig).
    DELETE lt_sig WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_sig WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_sig IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_Signat FIELDS ( PersonName Cpf RoleCode Email Phone IsPrimary ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x4 IN lt_sig INDEX INTO i4
                                               ( %cid       = |SG{ i4 }|
                                                 %is_draft  = if_abap_behv=>mk-off
                                                 PersonName = x4-PersonName
                                                 Cpf        = x4-Cpf
                                                 RoleCode   = x4-RoleCode
                                                 Email      = x4-Email
                                                 Phone      = x4-Phone
                                                 IsPrimary  = x4-IsPrimary
                                                 ValidFrom  = COND #( WHEN x4-ValidFrom < iv_from THEN iv_from ELSE x4-ValidFrom )
                                                 ValidTo    = child_to( iv_child_to = x4-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status     = 'V' ) ) ) )
        MAPPED DATA(ls_m4) FAILED DATA(ls_f4) REPORTED DATA(ls_r4).
    ENDIF.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_map).
    DELETE lt_map WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_map WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_map IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_OrgMap FIELDS ( CompanyCode Plant FiscalUnit BusinessPlace SourceSystem ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x5 IN lt_map INDEX INTO i5
                                               ( %cid        = |MP{ i5 }|
                                                 %is_draft   = if_abap_behv=>mk-off
                                                 CompanyCode = x5-CompanyCode
                                                 Plant       = x5-Plant
                                                 FiscalUnit  = x5-FiscalUnit
                                                  BusinessPlace = x5-BusinessPlace
                                                  SourceSystem  = x5-SourceSystem
                                                 ValidFrom   = COND #( WHEN x5-ValidFrom < iv_from THEN iv_from ELSE x5-ValidFrom )
                                                 ValidTo     = child_to( iv_child_to = x5-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status      = 'V' ) ) ) )
        MAPPED DATA(ls_m5) FAILED DATA(ls_f5) REPORTED DATA(ls_r5).
    ENDIF.

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_AccLink ALL FIELDS
      WITH VALUE #( ( CnpjUuid = iv_old %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_acc).
    DELETE lt_acc WHERE Status = 'I' OR Status = 'S' OR Status = 'O' OR Status = 'R'.
    DELETE lt_acc WHERE ValidTo IS NOT INITIAL AND ValidTo < iv_from.
    IF lt_acc IS NOT INITIAL.
      MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
        ENTITY Cnpj
          CREATE BY \_AccLink FIELDS ( CompanyCode ControllingArea CostCenter Ledger ChartOfAccounts
                                       Currency ValuationArea ValidFrom ValidTo Status )
          WITH VALUE #( ( CnpjUuid  = lv_new
                          %is_draft = if_abap_behv=>mk-off
                          %target   = VALUE #( FOR x6 IN lt_acc INDEX INTO i6
                                               ( %cid            = |AC{ i6 }|
                                                 %is_draft       = if_abap_behv=>mk-off
                                                 CompanyCode     = x6-CompanyCode
                                                 ControllingArea = x6-ControllingArea
                                                 CostCenter      = x6-CostCenter
                                                 Ledger          = x6-Ledger
                                                 ChartOfAccounts = x6-ChartOfAccounts
                                                 Currency        = x6-Currency
                                                 ValuationArea   = x6-ValuationArea
                                                 ValidFrom       = COND #( WHEN x6-ValidFrom < iv_from THEN iv_from ELSE x6-ValidFrom )
                                                 ValidTo         = child_to( iv_child_to = x6-ValidTo iv_parent_to = ls_c-ValidTo )
                                                 Status          = 'V' ) ) ) )
        MAPPED DATA(ls_m6) FAILED DATA(ls_f6) REPORTED DATA(ls_r6).
    ENDIF.

    IF create_approval( iv_uuid    = lv_new
                        iv_type    = `RETRO_VALIDITY`
                        iv_reason  = iv_reason
                        iv_from    = `R`
                        iv_to      = `A`
                        iv_payload = |\{"from_status":"R","to_status":"A","new_from":"{ iv_from DATE = RAW }","old_uuid":"{ iv_old }"\}| ) = abap_false.
      rv_text = `Falha ao registrar a solicitação.`.
    ENDIF.
  ENDMETHOD.


  METHOD trim_children.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Ie FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_ie).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Ie UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y1 IN lt_ie WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y1-%tky ValidTo = COND #( WHEN y1-ValidFrom > iv_to THEN y1-ValidFrom ELSE iv_to ) ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Im FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_im).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Im UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y2 IN lt_im WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y2-%tky ValidTo = COND #( WHEN y2-ValidFrom > iv_to THEN y2-ValidFrom ELSE iv_to ) ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Addr FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_addr).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Addr UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y3 IN lt_addr WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y3-%tky ValidTo = COND #( WHEN y3-ValidFrom > iv_to THEN y3-ValidFrom ELSE iv_to ) ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_Signat FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_sig).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Signat UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y4 IN lt_sig WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y4-%tky ValidTo = COND #( WHEN y4-ValidFrom > iv_to THEN y4-ValidFrom ELSE iv_to ) ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_OrgMap FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_map).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY OrgMap UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y5 IN lt_map WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y5-%tky ValidTo = COND #( WHEN y5-ValidFrom > iv_to THEN y5-ValidFrom ELSE iv_to ) ) ).

    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj BY \_AccLink FIELDS ( ValidFrom ValidTo )
      WITH VALUE #( ( CnpjUuid = iv_uuid %is_draft = if_abap_behv=>mk-off ) )
      RESULT DATA(lt_acc).
    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY AccLink UPDATE FIELDS ( ValidTo )
      WITH VALUE #( FOR y6 IN lt_acc WHERE ( ValidTo IS INITIAL OR ValidTo > iv_to )
                    ( %tky = y6-%tky ValidTo = COND #( WHEN y6-ValidFrom > iv_to THEN y6-ValidFrom ELSE iv_to ) ) ).
  ENDMETHOD.


  METHOD newVersion.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason new_from = <k>-%param-NewFrom ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `NEWVERSION` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD correctCnpj.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason new_cnpj = <k>-%param-NewCnpj ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `CORRECT` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD reactivate.
    DATA lt_reqs TYPE ty_reqs.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<k>).
      APPEND VALUE #( cnpj_uuid = <k>-CnpjUuid reason = <k>-%param-Reason ) TO lt_reqs.
    ENDLOOP.
    DATA(lt_res) = run( iv_op = `REACTIVATE` it_reqs = lt_reqs ).
    LOOP AT lt_res INTO DATA(ls_res) WHERE text IS NOT INITIAL.
      READ TABLE keys ASSIGNING <k> WITH KEY CnpjUuid = ls_res-cnpj_uuid.
      CHECK sy-subrc = 0.
      APPEND VALUE #( %tky = <k>-%tky ) TO failed-cnpj.
      APPEND VALUE #( %tky = <k>-%tky
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_res-text ) ) TO reported-cnpj.
    ENDLOOP.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_after).
    result = VALUE #( FOR r IN lt_after ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.


  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto
    " ZTXO_ORG (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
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
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                                    THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD UploadFile.
    " Botão "Carregar arquivo" da lista de CNPJs: cria o job de carga (CNPJ).
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'CNPJ'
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
          TO reported-cnpj.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-cnpj.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = lv_text ) )
          TO reported-cnpj.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD SetInitialStatus.
    " Todo registro nasce com status N (Novo/Proposto).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cnpj).

    DELETE lt_cnpj WHERE Status IS NOT INITIAL.
    CHECK lt_cnpj IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR ls_cnpj IN lt_cnpj LET lv_st = zcl_txo_status=>initial( 'CNPJ' ) IN
                      ( %tky   = ls_cnpj-%tky
                        Status = lv_st ) ).
  ENDMETHOD.


  METHOD DeriveFromCnpj.
    " Normaliza o CNPJ (RN-01) e deriva raiz, ordem, matriz (RN-02) e o
    " vínculo com a raiz existente pelo prefixo de 8 posições.
    " O Cnpj só é regravado quando a normalização muda o valor; regravá-lo
    " sempre dispararia esta mesma determination em loop (dump).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        FIELDS ( Cnpj )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cnpj).

    DATA lt_update    TYPE TABLE FOR UPDATE zr_txo_cnpj.
    DATA lv_root8     TYPE c LENGTH 8.
    DATA lv_order4    TYPE c LENGTH 4.
    DATA lv_is_hq     TYPE c LENGTH 1.
    DATA lv_root_uuid TYPE sysuuid_x16.
    DATA lv_cnpj14    TYPE c LENGTH 14.
    DATA lv_dups      TYPE i.

    LOOP AT lt_cnpj INTO DATA(ls_cnpj).
      DATA(lv_norm) = zcl_txo_cnpj=>normalize( ls_cnpj-Cnpj ).

      CLEAR: lv_root8, lv_order4, lv_is_hq, lv_root_uuid.

      " Alerta (não bloqueia): o CNPJ já existe como outra versão. A regra que
      " barra a gravação é a ValidateValidity (sobreposição de vigência).
      APPEND VALUE #( %tky        = ls_cnpj-%tky
                      %state_area = 'DUPLICATE_CNPJ' )
        TO reported-cnpj.
      lv_cnpj14 = lv_norm.
      CLEAR lv_dups.
      IF lv_cnpj14 IS NOT INITIAL.
        SELECT COUNT( * )
          FROM zr_txo_cnpj
          WHERE Cnpj     =  @lv_cnpj14
            AND CnpjUuid <> @ls_cnpj-CnpjUuid
            AND Status   IN ( 'N', 'V', 'A' )
          INTO @lv_dups.
      ENDIF.
      IF lv_dups > 0.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'DUPLICATE_CNPJ'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-warning
                                        text     = |CNPJ já cadastrado: informe nova vigência.| )
                        %element-Cnpj = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.
      lv_root8 = zcl_txo_cnpj=>root_of( lv_norm ).
      IF strlen( lv_norm ) >= 12.
        lv_order4 = substring( val = lv_norm off = 8 len = 4 ).
      ENDIF.
      IF lv_order4 = '0001'.
        lv_is_hq = abap_true.
      ENDIF.

      IF lv_root8 IS NOT INITIAL.
        " Raiz mais recente com o mesmo prefixo (apenas registros ativos)
        SELECT RootUuid
          FROM zr_txo_root
          WHERE RootCnpj = @lv_root8
          ORDER BY ValidFrom DESCENDING
          INTO TABLE @DATA(lt_roots)
          UP TO 1 ROWS.
        IF sy-subrc = 0.
          lv_root_uuid = lt_roots[ 1 ]-RootUuid.
        ENDIF.
      ENDIF.

      APPEND VALUE #( %tky      = ls_cnpj-%tky
                      Cnpj      = lv_norm
                      CnpjRoot  = lv_root8
                      CnpjOrder = lv_order4
                      IsHq      = lv_is_hq
                      RootUuid  = lv_root_uuid
                      %control  = VALUE #( Cnpj      = COND #( WHEN lv_norm <> ls_cnpj-Cnpj THEN if_abap_behv=>mk-on ELSE if_abap_behv=>mk-off )
                                           CnpjRoot  = if_abap_behv=>mk-on
                                           CnpjOrder = if_abap_behv=>mk-on
                                           IsHq      = if_abap_behv=>mk-on
                                           RootUuid  = if_abap_behv=>mk-on ) )
        TO lt_update.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateCrt.
    " Fiscal, item 3: o CRT da NF-e fica em campo próprio (1 Simples, 2 excesso de sublimite,
    " 3 Regime Normal, 4 MEI) e precisa ser compatível com o regime tributário informado.
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj FIELDS ( TaxRegime Crt CnaeMain ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_c).

    LOOP AT lt_c INTO DATA(ls_c).
      APPEND VALUE #( %tky = ls_c-%tky %state_area = 'VALIDATE_CRT' ) TO reported-cnpj.

      " Fiscal, item 6: CNAE principal com 7 dígitos e, com a lista CNAE carregada, existente nela.
      DATA(lv_cnae_text) = ``.
      IF ls_c-CnaeMain IS NOT INITIAL.
        IF NOT matches( val = condense( ls_c-CnaeMain ) pcre = `[0-9]{7}` ).
          lv_cnae_text = |CNAE: informe 7 dígitos.|.
        ELSEIF zcl_txo_ibge=>list_loaded( 'CNAE' ) = abap_true
           AND zcl_txo_ibge=>code_in_list( iv_list = 'CNAE' iv_code = ls_c-CnaeMain ) = abap_false.
          lv_cnae_text = |CNAE fora da lista oficial.|.
        ENDIF.
      ENDIF.
      IF lv_cnae_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_c-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_c-%tky
                        %state_area = 'VALIDATE_CRT'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_cnae_text )
                        %element-CnaeMain = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.

      DATA(lv_text) = ``.
      IF ls_c-Crt IS NOT INITIAL.
        IF zcl_txo_ibge=>code_in_list( iv_list = 'CRT' iv_code = ls_c-Crt ) = abap_false.
          lv_text = |CRT inválido: use 1, 2, 3 ou 4.|.
        ELSEIF ls_c-TaxRegime = '05' AND ls_c-Crt <> '4'.
          lv_text = |MEI exige CRT 4.|.
        ELSEIF ls_c-TaxRegime = '04' AND ls_c-Crt <> '1' AND ls_c-Crt <> '2'.
          lv_text = |Simples Nacional exige CRT 1 ou 2.|.
        ELSEIF ( ls_c-TaxRegime = '01' OR ls_c-TaxRegime = '02' OR ls_c-TaxRegime = '03' ) AND ls_c-Crt <> '3'.
          lv_text = |Lucro Real, Presumido e Arbitrado exigem CRT 3.|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_c-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_c-%tky
                        %state_area = 'VALIDATE_CRT'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = lv_text )
                        %element-Crt = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateCnpj.
    " ORG-VAL-005 / mensagem 003: formato (12 alfanuméricos + 2 dígitos)
    " e dígito verificador (módulo 11, código ASCII - 48).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        FIELDS ( Cnpj )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cnpj).

    LOOP AT lt_cnpj INTO DATA(ls_cnpj).
      " Limpa mensagens anteriores desta validação (draft)
      APPEND VALUE #( %tky        = ls_cnpj-%tky
                      %state_area = 'VALIDATE_CNPJ' )
        TO reported-cnpj.

      IF zcl_txo_cnpj=>is_valid( ls_cnpj-Cnpj ) = abap_false.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_CNPJ'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |CNPJ inválido (formato ou dígito verificador).| )
                        %element-Cnpj = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateRootLink.
    " ORG-VAL-006: CNPJ vinculado a raiz existente (ET: mensagem 005/006).
    " ORG-VAL-007 (mensagem 007): prefixo do CNPJ = raiz.
    " ORG-VAL-020 (mensagem 010): vigência do CNPJ dentro da vigência da raiz.
    " A exigência de raiz ATIVA (status A) fica para a Fase 6 (aprovação).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        FIELDS ( Cnpj CnpjRoot RootUuid ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cnpj).

    DATA lv_root_cnpj  TYPE c LENGTH 8.
    DATA lv_root_from  TYPE d.
    DATA lv_root_to    TYPE d.
    DATA lv_root_found TYPE abap_boolean.
    DATA lv_root_status TYPE c LENGTH 1.

    LOOP AT lt_cnpj INTO DATA(ls_cnpj).
      APPEND VALUE #( %tky        = ls_cnpj-%tky
                      %state_area = 'VALIDATE_ROOT_LINK' )
        TO reported-cnpj.

      CLEAR: lv_root_cnpj, lv_root_from, lv_root_to, lv_root_found, lv_root_status.

      IF ls_cnpj-RootUuid IS NOT INITIAL.
        READ ENTITIES OF zr_txo_root
          ENTITY Root
            FIELDS ( RootCnpj ValidFrom ValidTo Status )
            WITH VALUE #( ( RootUuid = ls_cnpj-RootUuid ) )
          RESULT DATA(lt_root_read).
        IF lt_root_read IS NOT INITIAL.
          lv_root_found = abap_true.
          lv_root_cnpj  = lt_root_read[ 1 ]-RootCnpj.
          lv_root_from  = lt_root_read[ 1 ]-ValidFrom.
          lv_root_to    = lt_root_read[ 1 ]-ValidTo.
          lv_root_status = lt_root_read[ 1 ]-Status.
        ENDIF.
      ENDIF.

      IF lv_root_found = abap_false.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_ROOT_LINK'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |CNPJ sem vínculo com raiz existente.| )
                        %element-Cnpj = if_abap_behv=>mk-on )
          TO reported-cnpj.
        CONTINUE.
      ENDIF.

      IF lv_root_cnpj <> ls_cnpj-CnpjRoot.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_ROOT_LINK'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |O prefixo do CNPJ não corresponde à raiz.| )
                        %element-Cnpj = if_abap_behv=>mk-on )
          TO reported-cnpj.
        CONTINUE.
      ENDIF.

      " ORG-VAL-004 e 006: a raiz precisa estar ativa (status A).
      IF lv_root_status <> 'A'.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_ROOT_LINK'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |A raiz precisa estar ativa.| )
                        %element-Cnpj = if_abap_behv=>mk-on )
          TO reported-cnpj.
        CONTINUE.
      ENDIF.

      " ORG-VAL-020: só avalia se o intervalo do CNPJ é válido (a 008 reporta o resto)
      IF zcl_txo_validity=>is_valid_range( iv_from = ls_cnpj-ValidFrom
                                           iv_to   = ls_cnpj-ValidTo ) = abap_true
         AND zcl_txo_validity=>is_inside( iv_from  = ls_cnpj-ValidFrom
                                          iv_to    = ls_cnpj-ValidTo
                                          iv_pfrom = lv_root_from
                                          iv_pto   = lv_root_to ) = abap_false.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_ROOT_LINK'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |A vigência está fora da vigência do registro pai.| )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD ValidateValidity.
    " ORG-VAL-008 (mensagens 008 e 009): vigência válida e sem sobreposição
    " com outra versão do MESMO CNPJ (status N, V ou A), no banco e na
    " própria gravação. Fim de vigência vazio = aberto (31.12.9999).
    READ ENTITIES OF zr_txo_cnpj IN LOCAL MODE
      ENTITY Cnpj
        FIELDS ( Cnpj ValidFrom ValidTo Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_cnpj).

    DATA lv_overlap TYPE abap_boolean.
    DATA lv_initial TYPE d.

    LOOP AT lt_cnpj INTO DATA(ls_cnpj).
      APPEND VALUE #( %tky        = ls_cnpj-%tky
                      %state_area = 'VALIDATE_VALIDITY' )
        TO reported-cnpj.

      " 1) Intervalo: início informado e início <= fim
      IF zcl_txo_validity=>is_valid_range( iv_from = ls_cnpj-ValidFrom
                                           iv_to   = ls_cnpj-ValidTo ) = abap_false.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |Vigência inválida: início > fim ou ausente.| )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-cnpj.
        CONTINUE.
      ENDIF.

      " Sem CNPJ informado não há com o que comparar (a obrigatoriedade já é tratada)
      IF ls_cnpj-Cnpj IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_to) = zcl_txo_validity=>end_of( ls_cnpj-ValidTo ).
      CLEAR lv_overlap.

      " 2) Contra o banco: outras versões do mesmo CNPJ
      DATA(lv_count) = zcl_txo_db_check=>cnpj_overlap_count( iv_cnpj = ls_cnpj-Cnpj iv_uuid = ls_cnpj-CnpjUuid iv_from = ls_cnpj-ValidFrom iv_to = lv_to ).
      IF lv_count > 0 AND ls_cnpj-Status <> 'V'.
        lv_overlap = abap_true.
      ENDIF.

      " 3) Contra outras instâncias da mesma gravação
      IF lv_overlap = abap_false.
        LOOP AT lt_cnpj INTO DATA(ls_other)
             WHERE CnpjUuid <> ls_cnpj-CnpjUuid
               AND Cnpj      = ls_cnpj-Cnpj.
          IF zcl_txo_validity=>overlaps( iv_from1 = ls_cnpj-ValidFrom
                                         iv_to1   = ls_cnpj-ValidTo
                                         iv_from2 = ls_other-ValidFrom
                                         iv_to2   = ls_other-ValidTo ) = abap_true.
            lv_overlap = abap_true.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.

      IF lv_overlap = abap_true.
        APPEND VALUE #( %tky = ls_cnpj-%tky ) TO failed-cnpj.
        APPEND VALUE #( %tky        = ls_cnpj-%tky
                        %state_area = 'VALIDATE_VALIDITY'
                        %msg        = new_message_with_text(
                                        severity = if_abap_behv_message=>severity-error
                                        text     = |A vigência sobrepõe outro registro existente.| )
                        %element-ValidFrom = if_abap_behv=>mk-on )
          TO reported-cnpj.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

