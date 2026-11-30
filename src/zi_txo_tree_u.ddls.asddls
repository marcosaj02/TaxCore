@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'Nós da árvore organizacional'
define view entity ZI_TXO_TREE_U
  as select from ztxo_root
{
  key bintohex( root_uuid )              as NodeId,
      cast( '' as abap.char(32) )        as ParentId,
      cast( 'ROOT' as abap.char(8) )     as NodeType,
      cast( group_name as abap.char(80) ) as NodeText,
      cast( root_cnpj as abap.char(14) ) as Code,
      status                             as Status
}
union all select from ztxo_cnpj
{
  key bintohex( cnpj_uuid )              as NodeId,
      bintohex( root_uuid )              as ParentId,
      cast( 'CNPJ' as abap.char(8) )     as NodeType,
      cast( legal_name as abap.char(80) ) as NodeText,
      cast( cnpj as abap.char(14) )      as Code,
      status                             as Status
}
