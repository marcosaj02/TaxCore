@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Tipo de escopo'
@Search.searchable: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TXO_VH_SCOPE
  as select from ztxo_codelist
{
      @ObjectModel.text.element: [ 'Description' ]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Escopo'
  key cast( code as abap.char( 10 ) ) as Code,

      @Search.defaultSearchElement: true
      @Semantics.text: true
      @EndUserText.label: 'Descrição'
      description                     as Description,

      @UI.hidden: true
      sort_no                         as SortNo
}
where
      list_name = 'SCOPE_TYPE'
  and is_active = 'X'
