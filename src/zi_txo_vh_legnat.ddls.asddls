@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Natureza jurídica'
@Search.searchable: true
define view entity ZI_TXO_VH_LEGNAT
  as select from ztxo_codelist
{
      @ObjectModel.text.element: [ 'Description' ]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Natureza jurídica'
  key cast( code as abap.char( 4 ) ) as Code,

      @Search.defaultSearchElement: true
      @Semantics.text: true
      @EndUserText.label: 'Descrição'
      description                    as Description,

      @UI.hidden: true
      sort_no                        as SortNo
}
where
      list_name = 'LEGAL_NATURE'
  and is_active = 'X'
