CLASS zcl_txo_region_load DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_region_load IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Carga inicial (ET 4.6): as 27 UFs do Brasil, país BR. Só insere o que não existe.
    TYPES: BEGIN OF ty_uf,
             uf    TYPE c LENGTH 3,
             name  TYPE c LENGTH 60,
             group TYPE c LENGTH 60,
           END OF ty_uf.
    DATA lt_uf TYPE STANDARD TABLE OF ty_uf WITH EMPTY KEY.
    lt_uf = VALUE #(
      ( uf = 'AC' name = 'Acre'                group = 'Norte' )
      ( uf = 'AL' name = 'Alagoas'             group = 'Nordeste' )
      ( uf = 'AP' name = 'Amapá'               group = 'Norte' )
      ( uf = 'AM' name = 'Amazonas'            group = 'Norte' )
      ( uf = 'BA' name = 'Bahia'               group = 'Nordeste' )
      ( uf = 'CE' name = 'Ceará'               group = 'Nordeste' )
      ( uf = 'DF' name = 'Distrito Federal'    group = 'Centro-Oeste' )
      ( uf = 'ES' name = 'Espírito Santo'      group = 'Sudeste' )
      ( uf = 'GO' name = 'Goiás'               group = 'Centro-Oeste' )
      ( uf = 'MA' name = 'Maranhão'            group = 'Nordeste' )
      ( uf = 'MT' name = 'Mato Grosso'         group = 'Centro-Oeste' )
      ( uf = 'MS' name = 'Mato Grosso do Sul'  group = 'Centro-Oeste' )
      ( uf = 'MG' name = 'Minas Gerais'        group = 'Sudeste' )
      ( uf = 'PA' name = 'Pará'                group = 'Norte' )
      ( uf = 'PB' name = 'Paraíba'             group = 'Nordeste' )
      ( uf = 'PR' name = 'Paraná'              group = 'Sul' )
      ( uf = 'PE' name = 'Pernambuco'          group = 'Nordeste' )
      ( uf = 'PI' name = 'Piauí'               group = 'Nordeste' )
      ( uf = 'RJ' name = 'Rio de Janeiro'      group = 'Sudeste' )
      ( uf = 'RN' name = 'Rio Grande do Norte' group = 'Nordeste' )
      ( uf = 'RS' name = 'Rio Grande do Sul'   group = 'Sul' )
      ( uf = 'RO' name = 'Rondônia'            group = 'Norte' )
      ( uf = 'RR' name = 'Roraima'             group = 'Norte' )
      ( uf = 'SC' name = 'Santa Catarina'      group = 'Sul' )
      ( uf = 'SP' name = 'São Paulo'           group = 'Sudeste' )
      ( uf = 'SE' name = 'Sergipe'             group = 'Nordeste' )
      ( uf = 'TO' name = 'Tocantins'           group = 'Norte' ) ).

    DATA(lv_new) = 0.
    DATA(lv_old) = 0.
    LOOP AT lt_uf INTO DATA(ls_uf).
      SELECT SINGLE @abap_true FROM ztxo_region
        WHERE country = 'BR' AND region = @ls_uf-uf INTO @DATA(lv_exists).
      IF sy-subrc = 0.
        lv_old = lv_old + 1.
        CONTINUE.
      ENDIF.

      GET TIME STAMP FIELD DATA(lv_ts).
      DATA(ls_row) = VALUE ztxo_region(
        client                = sy-mandt
        region_uuid           = cl_system_uuid=>create_uuid_x16_static( )
        country               = 'BR'
        region                = ls_uf-uf
        region_name           = ls_uf-name
        group_name            = ls_uf-group
        is_active             = 'X'
        created_by            = sy-uname
        created_at            = lv_ts
        last_changed_by       = sy-uname
        last_changed_at       = lv_ts
        local_last_changed_at = lv_ts ).
      INSERT ztxo_region FROM @ls_row.
      lv_new = lv_new + 1.
    ENDLOOP.
    out->write( |Carga concluída: { lv_new } inseridas, { lv_old } já existiam.| ).
  ENDMETHOD.

ENDCLASS.

