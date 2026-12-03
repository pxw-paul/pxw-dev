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
    if ..peek(1)="""" {
        set q1=..next()
        set instring=1
        set ch50=..stream.PeekToEol()
        set pos=1
        while $e(ch50,pos)'="" && instring {
            set ch=$e(ch50,pos),ch2=$e(ch50,pos+1)
            ; embedded quotes or end of string
            if ch="""" {
                if ch2="""" {
                    set pos=pos+2
                } else {
                    set instring=0
                }
            } else {
                set pos=pos+1
            }
        }
        set string=..nextNotEOL(pos-1)
        set q2=..next()
        set atom=..newAtom(ParentElement.type,string)
        set atom.start=q1
        set atom.end=q2
        do ParentElement.AddPart(atom)
        set ok=1
    } else {
        s ch50=..stream.PeekToEol()
        set pos=1
        if $e(ch50,pos)="%" set pos=pos+1
        if $e(ch50,pos)="%" set pos=pos+1
        if $e(ch50,pos)="_" set pos=pos+1
        if $e(ch50,pos)?1A set pos=pos+1
        if pos>1 {
            while ($e(ch50,pos,pos)?1AN) || ($e(ch50,pos,pos)="_") {
                set pos=pos+1
            }
            set atom=..newAtom(ParentElement.type,..nextNotEOL(pos-1))
            do ParentElement.AddPart(atom)
            set ok=1
        } else {
            set ok=0
        }
    }
    $$$DEBUGMethodEnd
    quit ok
}

/// sql_number ::= 'NEED NUMBER'
///  summary=S
///  type=group
Method SqlNumber(ParentElement As PXW.DEV.BNF.Element, ByRef subElement As PXW.DEV.BNF.Elements.SQL) As %Library.Boolean
{
	$$$DEBUGMethodBegin
	$$$BNFPATH
	;$$$DEBUG("%path="_%path)
    Set digits="01234567890."
	Set n="",done=0
	While ('..eof()) && (digits[..peek(1)) {
		Set n=n_..next()
        Set done=1
	}
    ; -123.456E
    If done,((..peek(1)="E") || (..peek(1)="e")) {
        Set n=n_..nextNotEOL(1)
        ; 123.456E-
        If ..peek(1)="-"{
            Set n=n_..nextNotEOL(1)
        }

        ; -123.456E-789
        While (..peek(1)?1N) {
            Set n=n_..nextNotEOL(1)
        }
    }
    
	If done {
        Set atom=..newAtom("Number",n)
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
    if parser.ThisObjectDirectProperty(subElement) {
        set ok=1
    } elseIf parser.Variable(subElement) {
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
    if parser.ThisObjectDirectProperty(subElement) {
        set ok=1
    } elseIf parser.VariableSet(subElement) {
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
