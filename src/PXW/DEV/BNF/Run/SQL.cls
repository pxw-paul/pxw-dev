Class PXW.DEV.BNF.Run.SQL Extends PXW.DEV.BNF.GEN.SQL
{

/// Set to CDEF, COS
Property commentMode As %String [ InitialExpression = "SQL" ];

Method Identifier(ParentElement As PXW.DEV.BNF.Element) As %Boolean
{
    $$$DEBUGMethodBegin
    $$$BNFPATH
	;$$$DEBUG("%path="_%path)

    ;d ..skipWhiteSpaceAndComments()
    Do:('..whitespace&&'..comment) ..skipWhiteSpaceAndComments()

    ; identifiers can be strings ""
    If ..peek(1)="""" {
        Set q1=..next()
        Set instring=1
        Set ch50=..stream.PeekToEol()
        Set pos=1
        While $EXTRACT(ch50,pos)'="" && instring {
            Set ch=$EXTRACT(ch50,pos),ch2=$EXTRACT(ch50,pos+1)
            ; embedded quotes or end of string
            If ch="""" {
                If ch2="""" {
                    Set pos=pos+2
                } Else {
                    Set instring=0
                }
            } Else {
                Set pos=pos+1
            }
        }
        Set string=..nextNotEOL(pos-1)
        Set q2=..next()
        Set atom=..newAtom(ParentElement.type,string)
        Set atom.start=q1
        Set atom.end=q2
        Do ParentElement.AddPart(atom)
        Set ok=1
    } Else {
        Set ch50=..stream.PeekToEol()
        Set pos=1
        If $EXTRACT(ch50,pos)="%" Set pos=pos+1
        If $EXTRACT(ch50,pos)="%" Set pos=pos+1
        If $EXTRACT(ch50,pos)="_" Set pos=pos+1
        If $EXTRACT(ch50,pos)?1A Set pos=pos+1
        If pos>1 {
            While ($EXTRACT(ch50,pos,pos)?1AN) || ($EXTRACT(ch50,pos,pos)="_") {
                Set pos=pos+1
            }
            Set atom=..newAtom(ParentElement.type,..nextNotEOL(pos-1))
            Do ParentElement.AddPart(atom)
            Set ok=1
        } Else {
            Set ok=0
        }
    }
    $$$DEBUGMethodEnd
    Quit ok
}

/// sql_number ::= 'NEED NUMBER'
///  summary=S
///  type=group
Method SqlNumber(ParentElement As PXW.DEV.BNF.Element, ByRef subElement As PXW.DEV.BNF.Elements.SQL) As %Library.Boolean
{
	$$$DEBUGMethodBegin
	$$$BNFPATH
    Set ch50=..stream.PeekToEol()
    Set pos=1,dot=0
    If $EXTRACT(ch50,pos)=".",$EXTRACT(ch50,pos+1)?1N Set pos=pos+1,dot=1
    If $EXTRACT(ch50,pos)?1N Set pos=pos+1
    If pos>1 {
        ; 123
        While $EXTRACT(ch50,pos)?1N { Set pos=pos+1 }
        ; 123.
        If 'dot,$EXTRACT(ch50,pos)="." { Set pos=pos+1 }
        ; 123.456
        While $EXTRACT(ch50,pos)?1N { Set pos=pos+1 }
        ; 123.456E
        If ($EXTRACT(ch50,pos)="E") || ($EXTRACT(ch50,pos)="e") {
            Set pos=pos+1
            ; 123.456E-
            If $EXTRACT(ch50,pos)="-" { Set pos=pos+1 }
            ; 123.456E-78
            While $EXTRACT(ch50,pos)?1N { Set pos=pos+1 }
        }
        Set atom=..newAtom("Number",..next(pos-1))
        Do ParentElement.AddPart(atom)
        Set ok=1
    } Else {
        Set ok=0
    }
	$$$DEBUGMethodEnd
	Quit ok
}

/// sql_string ::= 'NEED STRING'
///  summary=S
///  type=group
Method SqlString(ParentElement As PXW.DEV.BNF.Element, ByRef subElement As PXW.DEV.BNF.Elements.SQL) As %Library.Boolean
{
    $$$DEBUGMethodBegin
	$$$BNFPATH
	;$$$DEBUG("%path="_%path)
    Do:('..whitespace&&'..comment) ..skipWhiteSpaceAndComments()

    Set ok=1
    Set quote=..peek(1)
    If quote'="'" {
        Set ok=0
    }

    If ok {
        $$$BNFSTART(subElement)

        Set n=..next()
        Set instring=1
        While '..eof() && instring {
            Set chs=..peek(2)
            Set ch=$EXTRACT(chs,1),ch2=$EXTRACT(chs,2)
            ; embedded quotes or end of string?
            If ch=quote {
                If ch2=quote {
                    Set n=n_..next()_..next()
                } Else {
                    Set instring=0
                    Set n=n_..next()
                }
            } Else {
                Set n=n_..next()
            }
        }
        Set o=..newAtom("String",n)
        Do subElement.AddPart(o)
        $$$BNFCOMMIT(subElement,ParentElement)
    }
    $$$DEBUGMethodEnd
    Quit ok
}

Method SqlCosVariable(ParentElement As PXW.DEV.BNF.Element) As %Library.Boolean
{
	#dim atom as PXW.DEV.Atom
    $$$DEBUGMethodBegin
	$$$BNFPATH
 	$$$BNFSTART(subElement)
    Set ok=0
 
    Set parser=##class(PXW.DEV.BNF.Run.COS).%New()
    Set parser.stream=..stream
    Set parser.codemode="COSSQL" ; not really true, should only be set for TRIGGERS but at this point we don't know where we are! and we should treat these as field names
    Set parser.whitespace=..whitespace
    Set parser.comment=..comment
    ;d parser.skipWhiteSpaceAndComments()
    If parser.ThisObjectDirectProperty(subElement) {
        Set ok=1
    } ElseIf parser.Variable(subElement) {
        Set ok=1
    } 
    If ok=1 {
        Set ..whitespace=parser.whitespace
        Set ..comment=parser.comment
        $$$BNFCOMMIT(subElement,ParentElement)
    } Else {
        $$$BNFROLLBACK(subElement)
    }
    $$$DEBUGMethodEnd
    Quit ok
}

Method SqlCosVariableSet(ParentElement As PXW.DEV.BNF.Element) As %Library.Boolean
{
	#dim atom as PXW.DEV.Atom
    $$$DEBUGMethodBegin
	$$$BNFPATH
 	$$$BNFSTART(subElement)
    Set ok=0
 
    Set parser=##class(PXW.DEV.BNF.Run.COS).%New()
    Set parser.stream=..stream
    Set parser.codemode="COSSQL" ; not really true, should only be set for TRIGGERS but at this point we don't know where we are! and we should treat these as field names
    Set parser.whitespace=..whitespace
    Set parser.comment=..comment
    ;d parser.skipWhiteSpaceAndComments()
    If parser.ThisObjectDirectProperty(subElement) {
        Set ok=1
    } ElseIf parser.VariableSet(subElement) {
        Set ok=1
    } 
    If ok=1 {
        Set ..whitespace=parser.whitespace
        Set ..comment=parser.comment
        $$$BNFCOMMIT(subElement,ParentElement)
    } Else {
        $$$BNFROLLBACK(subElement)
    }
    $$$DEBUGMethodEnd
    Quit ok
}


Method skipComments(ch10 As %String) As %Boolean
{
    If $EXTRACT(ch10,1,2)="--" Set ..comment=..readLineComment("--") Quit 1
    If $EXTRACT(ch10,1,2)="/*" Set ..comment=..readBlockComment() Quit 1
    Quit 0
}

}
