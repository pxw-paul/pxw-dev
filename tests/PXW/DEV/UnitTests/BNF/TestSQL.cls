Class PXW.DEV.UnitTests.BNF.TestSQL Extends %UnitTest.TestCase
{

Method TestIdentifier()
{
    ; valid names
    Set pmeth="Identifier"
    Do $$$AssertEquals(..parseAndFlat("x",pmeth),":x")
    Do $$$AssertEquals(..parseAndFlat("ab.cde",pmeth),":ab") ; just the first part up to .
    Do $$$AssertEquals(..parseAndFlat("ab1",pmeth),":ab1")
    Do $$$AssertEquals(..parseAndFlat("ab1cde",pmeth),":ab1cde")
    Do $$$AssertEquals(..parseAndFlat("%",pmeth),":%")
    Do $$$AssertEquals(..parseAndFlat("%abc",pmeth),":%abc")
    Do $$$AssertEquals(..parseAndFlat("%123",pmeth),":%123")
    Do $$$AssertEquals(..parseAndFlat("%%a",pmeth),":%%a")
    Do $$$AssertEquals(..parseAndFlat("%%",pmeth),":%%")

    Do $$$AssertEquals(..parseAndFlat("%%_",pmeth),":%%_")
    Do $$$AssertEquals(..parseAndFlat("_abc",pmeth),":_abc")
    Do $$$AssertEquals(..parseAndFlat("a_b_c",pmeth),":a_b_c")

    Do $$$AssertEquals(..parseAndFlat("""name in string""",pmeth),":name in string")

    ; return nothing, no valid name
    Do $$$AssertEquals(..parseExpectFail("1",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("+",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("1a",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("-",pmeth),0)
}

Method TestNumber()
{
    
    ; valid names
    Set pmeth="SqlNumber"
    Do $$$AssertEquals(..parseAndFlat("1",pmeth),"Number:1")
    Do $$$AssertEquals(..parseAndFlat("1234567890",pmeth),"Number:1234567890") 
    Do $$$AssertEquals(..parseAndFlat("23.456",pmeth),"Number:23.456")
    Do $$$AssertEquals(..parseAndFlat("3.00000001",pmeth),"Number:3.00000001")
    Do $$$AssertEquals(..parseAndFlat(".01",pmeth),"Number:.01")
    Do $$$AssertEquals(..parseAndFlat("1.23E45",pmeth),"Number:1.23E45")
    Do $$$AssertEquals(..parseAndFlat("1.23e45",pmeth),"Number:1.23e45")
    Do $$$AssertEquals(..parseAndFlat("1E45",pmeth),"Number:1E45")
    
    Do $$$AssertEquals(..parseAndFlat("2.3e45E",pmeth),"Number:2.3e45") ; stops at second E
    Do $$$AssertEquals(..parseAndFlat("2.3.",pmeth),"Number:2.3") ; stops at second .
    Do $$$AssertEquals(..parseAndFlat(".345.6",pmeth),"Number:.345") ; stops at second .

    ; return nothing, no valid number
    Do $$$AssertEquals(..parseExpectFail("+",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("A",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("a",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail("E",pmeth),0)
    Do $$$AssertEquals(..parseExpectFail(".E",pmeth),0)

}

Method TestSelect()
{
    Do $$$AssertEquals(..parseAndFlat("SELECT cola,colb"),"SelectCommand:{Keyword:SELECT,SelectList:{ColumnName:cola,,,ColumnName:colb}}")

    Do $$$AssertEquals(..parseAndFlat("SELECT cola,colb FROM schema.table"),"SelectCommand:{Keyword:SELECT,SelectList:{ColumnName:cola,,,ColumnName:colb},FromClause:{Keyword:FROM,TableName:{SchemaName:schema,.,QualifiedIdentifier:table}}}")

    Do $$$AssertEquals(..parseAndFlat("SELECT t1.cola,t1.colb FROM schema.table AS t1"),"SelectCommand:{Keyword:SELECT,SelectList:{ColumnReference:{AliasName:t1,.,ColumnName:cola},,,ColumnReference:{AliasName:t1,.,ColumnName:colb}},FromClause:{Keyword:FROM,DirectTable:{TableName:{SchemaName:schema,.,QualifiedIdentifier:table},TableAsClause:{Keyword:AS,AliasName:t1}}}}")
}

Method TestSubSelect()
{
    Do $$$AssertEquals(..parseAndFlat("SELECT cola,colb FROM (SELECT * FROM schema.table)"),"SelectCommand:{Keyword:SELECT,SelectList:{ColumnName:cola,,,ColumnName:colb},FromClause:{Keyword:FROM,Subquery:{(,SelectCommand:{Keyword:SELECT,*,FromClause:{Keyword:FROM,TableName:{SchemaName:schema,.,QualifiedIdentifier:table}}},)}}}")

    Do $$$AssertEquals(..parseAndFlat("SELECT t1.cola,t1.colb FROM (SELECT * FROM schema.table) AS t1"),"SelectCommand:{Keyword:SELECT,SelectList:{ColumnReference:{AliasName:t1,.,ColumnName:cola},,,ColumnReference:{AliasName:t1,.,ColumnName:colb}},FromClause:{Keyword:FROM,DerivedTable:{Subquery:{(,SelectCommand:{Keyword:SELECT,*,FromClause:{Keyword:FROM,TableName:{SchemaName:schema,.,QualifiedIdentifier:table}}},)},TableAsClause:{Keyword:AS,AliasName:t1}}}}")
}

Method TestWith()
{
    do $$$AssertEquals(..parseAndFlat("WITH main AS (SELECT * FROM schema.table) SELECT * from main"),"QuerySpecification:{WithCommand:{Keyword:WITH,WithClause:{AliasName:main,Keyword:AS,(,SelectCommand:{Keyword:SELECT,*,FromClause:{Keyword:FROM,TableName:{SchemaName:schema,.,QualifiedIdentifier:table}}},)}},SelectCommand:{Keyword:SELECT,*,FromClause:{Keyword:from,QualifiedIdentifier:main}}}")

    do $$$AssertEquals(..parseAndFlat("WITH main AS (SELECT * FROM schema.table),second AS (SELECT cola,colb from main) SELECT colb FROM second"),"QuerySpecification:{WithCommand:{Keyword:WITH,WithClause:{AliasName:main,Keyword:AS,(,SelectCommand:{Keyword:SELECT,*,FromClause:{Keyword:FROM,TableName:{SchemaName:schema,.,QualifiedIdentifier:table}}},)},,,WithClause:{AliasName:second,Keyword:AS,(,SelectCommand:{Keyword:SELECT,SelectList:{ColumnName:cola,,,ColumnName:colb},FromClause:{Keyword:from,QualifiedIdentifier:main}},)}},SelectCommand:{Keyword:SELECT,ColumnName:colb,FromClause:{Keyword:FROM,QualifiedIdentifier:second}}}")
}

/// s str=##class(PXW.DEV.UnitTests.BNF.TestSQL).parseAndFlat("WITH main AS (SELECT * FROM schema.table) SELECT * from main","SqlProgram") w str
/// r "enter sql",!,sql s str=##class(PXW.DEV.UnitTests.BNF.TestSQL).parseAndFlat(sql,"SqlProgram") w !,str
ClassMethod parseAndFlat(text As %String, method As %String = "SqlProgram", class As %String = "PXW.DEV.BNF.Run.SQL") As %String
{
    Set a=..parse(text,method,class)
    Set str=..flatten(a)
    Quit str
}

/// s a=##class(PXW.DEV.UnitTests.BNF.TestSQL).parse("select cola,colb from table","SqlProgram")
ClassMethod parse(text As %String, method As %String = "SqlProgram", class As %String = "PXW.DEV.BNF.Run.SQL") As PXW.DEV.Element
{
    #dim x as PXW.DEV.BNF.super
    Set element=##class(PXW.DEV.Element).%New()
    Set %section=element
    Set x=$SYSTEM.OBJ.New(class)
    Set x.stream=##class(PXW.DEV.InputStream).NewString(text)
    Set ok=$METHOD(x,method,element)
    If 'ok $$$ThrowStatus($$$ERROR(5001,"Method "_method_" returned "_ok))
    Quit element
}

/// s a=##class(PXW.DEV.UnitTests.BNF.TestSQL).parse("select cola,colb from table","SqlProgram")
/// w ##class(PXW.DEV.UnitTests.BNF.TestSQL).flatten(a)
/// Get skip over all the junk levels and just report on atom content and elements that contain more than 1 part.
ClassMethod flatten(Element As PXW.DEV.Element) As %String
{
	#dim a as PXW.DEV.Atom
	#dim e as PXW.DEV.Element
	
	Set str=""
	Set akey=""
	Set sep=""
    If Element.partsCount()=1 {
        Set single=1
    } Else {
        Set single=0
    }
	If 'single {
        Set str=str_Element.type_":{"
    }
	For  {
		Set a=Element.partsGetNext(.akey)
		Quit:akey=""

        If a.%IsA("PXW.DEV.Element") {
            Set str=str_sep_..flatten(a)
        } ElseIf $PIECE(a.type,":",1)="punctuation" {
            Set str=str_sep_a.value
        } Else {
            Set str=str_sep_$PIECE(a.type,":",1)_":"_a.value
        }
		
		Set sep=","
	}
	If 'single {
        Set str=str_"}"
    }
	Quit str
}

ClassMethod parseExpectFail(text As %String, method As %String = "CosCodeBlock", class As %String = "PXW.DEV.BNF.Run.SQL") As %Boolean
{
    #dim x as PXW.DEV.BNF.super
    Set element=##class(PXW.DEV.Element).%New()
    Set %section=element
    ;Set x=$SYSTEM.OBJ.New(class)
    Set x=$CLASSMETHOD(class,"%New")
    Set x.stream=##class(PXW.DEV.InputStream).NewString(text)
    Set ok=$METHOD(x,method,element)
    ;If 'ok $$$ThrowStatus($$$ERROR(5001,"Method "_method_" returned "_ok))
    Quit ok
}
}
