Class PXW.Tools.DEV.Class Extends PXW.Tools.DEV.CodeDisplayPage
{

Parameter CodeType = "CLS";

ClassMethod WriteMainBody(ByRef scratch)
{
	Do ..HREFFrom(.cls,.path,.instance,.linenumber,.debug,.PropertyParameter,.FormatOptions)
	
	If cls["*" {
		Do ..WriteClassDir(cls) 
		Quit
	}

	Set ocls=..GetClassToLoad(cls,path,.bookmark,,.PropertyParameter)
	If ocls'=cls {
		Write "<p>Redirected from "_..EscapeHTML(cls)_"</p>"
	} 

	If ocls'="" {
		Do ..WriteClass(ocls,debug,bookmark,linenumber,.scratch,FormatOptions) 
	} Else {
		Write "<p>Unable to find class "_cls_"</p>"
	}
	Quit
}

/// /
/// If this class does not have the definition of what we are looking at then this returns the name of the class it might be inherited from, otherwise it returns null
ClassMethod GetClassToLoad(cls As %String, path As %String, Output bookmark As %String, Output method As %String, PropertyParameter As %String = "") As %String
{
	#dim ClassServer as PXW.DEV.Dictionary.ClassDefinitionObject

	Set ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace(%NS)
	; table name?
	Set method=""
	If PropertyParameter'="" {
		If ClassServer.GetPropertyParameterDetails(cls,path,PropertyParameter,.ocls) {
			Set method=PropertyParameter
			Set bookmark=method
		}
	} ElseIf cls["_" {
		If path'="" {
			Do ClassServer.GetClassPathFromTable(cls,path,.array)
			Set ocls=$LISTGET(array(array),1),bookmark=$LISTGET(array(array),2)
			If ocls="" Set ocls=cls
		} Else {
			Set ocls=ClassServer.GetClassNameFromTableName(cls)
			If ocls'="" {
				Set bookmark=$PIECE(path,"->",*)
			}
			If ocls="" {
				Set ocls=ClassServer.GetClassNameFromStoredProc(cls,.method)
				If ocls'="" {
					Set bookmark=method
				}
			}
		}
	} Else {
		; remove unwanted gaps at the start
		While $EXTRACT(path,1)="." { Set path=$EXTRACT(path,2,*) }
		If path'="" {
			Do ClassServer.GetClassPath(cls,path,.array)
			Set ocls=$LISTGET(array(array),1),(bookmark,method)=$LISTGET(array(array),2)
			If ocls="" Set ocls=cls
		} Else {
			Set ocls=cls
			Set (bookmark,method)=$PIECE(path,".",*)
		}
		If ocls'="" {
			; try as a direct class, or as a table
			Set classname=ClassServer.GetClassName(ocls)
			If classname="" {
				Set classname=ClassServer.GetClassNameFromTableName(ocls)
			}
			Set ocls=classname
		}
		Set bookmark=$TRANSLATE(bookmark,"#","") ; remove # from parameter
	}
	
	; work out if its in a superclass              
	If method'="" {
		If ClassServer.GetMethodDetails(ocls,method,,.origin,.stub) {
			If stub'="" {
				If $PIECE(stub,".",*)="q" {
					; method belongs to a query
					Set (bookmark,method)=$PIECE(stub,".",1)
				} ElseIf $PIECE(stub,".",*)="a" {
					; method belongs to a property
					Set (bookmark,method)=$PIECE(stub,".",1)
				} ElseIf $PIECE(stub,".",*)="i" {
					; method belongs to an index
					Set (bookmark,method)=$PIECE(stub,".",1)
				}
			} 
			If origin'="" {
				Set ocls=origin
			}
		} ElseIf ClassServer.GetPropertyDetails(ocls,method,,,,.origin) {
			Set ocls=origin
		} ElseIf $EXTRACT(method,1)="#",ClassServer.GetParameterDetails(ocls,$EXTRACT(method,2,*),,.origin) {
			Set ocls=origin
		}
	}
	Quit ocls
}

/// s %NS="LOCAL_USER" d ##class(PXW.Tools.DEV.Class).WriteClass("%iKnow.Classification.UI.ClassifierBuilder",1,"",0,.s)
ClassMethod WriteClass(ClassName As %String, Debug As %String, bookMark As %String = "", hiliteLineNo As %Integer, ByRef scratch, FormatOptions As %String = "")
{
	New %path
	Kill %pxw1
	#dim ele,element as PXW.DEV.Element
	Set zh=$ZHOROLOG
	Set showPaths=0,forceXref=0
	set monitor=0
    ;Write "<pre>"
	; Debug is only for the DISPLAY of the page, if you want to debug the parsing use the ParserTest page.
	If +Debug=1 $$$DEBUGNew(##class(PXW.Tools.Debugger).%ClassName(1))
	If Debug["$FILE" $$$DEBUGNew(##class(PXW.Debuggers.BasicToFile).%ClassName(1)) 
	If Debug["$PATHS" Set showPaths=1,%path="" ; no need to set any output its just for tooltips
	If Debug["$TIME" $$$DEBUGNew(##class(PXW.Tools.DebugTiming).%ClassName(1))
	If Debug["$XREF" Set forceXref=1
	If Debug["$MON" Set monitor=1
	
    Set output=##class(PXW.Tools.DEV.HTML.bnf).%New()
	Set output.ThisType=..#CodeType
	Set output.FormatEmbeddedSQl=$SELECT($$$UPPER(FormatOptions)["NOSQLFORMATTING":0,1:1)
	Set output.ClassCommentsAsDocumentation=$SELECT($$$UPPER(FormatOptions)["DOCBOOKMODE":1,1:0)
	Set output.ClassServer=##class(PXW.DEV.Dictionary.ClassDefinitionObject).OpenNamespace(%NS)
	Set sc=output.ClassServer.GetClassStudioText(ClassName,.text,.linesOfCode,.timestamp)
	Set zh(1,"load")=$ZHOROLOG-zh,zh=$ZHOROLOG

	If $$$ISOK(sc) {
		If Debug'="" {
			; display the original text from the server
			Write "<pre>"
			;w text
			Set ln=""
			For  {
				Set ln=$ORDER(linesOfCode(ln))
				Quit:ln=""
				Write !,"<span class=nocopy>"_ln_":"_"</span>"_..EscapeHTML(linesOfCode(ln))
			} 
			Write "</pre>"
		}
		Set zh(2,"display")=$ZHOROLOG-zh,zh=$ZHOROLOG

   		Set x=##class(PXW.DEV.BNF.Run.ClassDefinition).%New()
		Set x.stream=##class(PXW.DEV.InputStream).NewString(text)
		Set zh=$ZHOROLOG

		Set output.This=ClassName
		Set output.HiLiteLine=hiliteLineNo
		Set output.BookMark=bookMark
		Set output.showPaths=showPaths
        Do output.begin()
		Set scratch=output
		Set zh(4,"render start")=$ZHOROLOG-zh,zh=$ZHOROLOG

		If Debug'="$TIME" $$$DEBUGPause
		if monitor {
		    s metrics=$LISTFROMSTRING("RtnLine,Time,TotalTime")
			s routines=$LISTFROMSTRING("PXW.DEV.BNF.*,PXW.Tools.DEV.HTML.*")
			s sc=##class(%Monitor.System.LineByLine).Start(routines,metrics,$lb($j))
			i 'sc d ..WriteStatus(sc)
		}
		Set pzh=$ZHOROLOG,ptot=0
		Set ozh=$ZHOROLOG,otot=0
		Set element=##class(PXW.DEV.Element).%New()
		While x.cheese(element) {
			Set ptot=ptot+($ZHOROLOG-pzh)
			$$$DEBUGResume
			Set ozh=$ZHOROLOG
			Do output.middle(element)
			Set otot=otot+($ZHOROLOG-ozh)
			If Debug'="$TIME" $$$DEBUGPause
			Set pzh=$ZHOROLOG

			If Debug["$WRITE" {
				;ZWrite output.Analyser
				Do element.write()
			}

			Set element=##class(PXW.DEV.Element).%New()
			;zw output.Analyser
		}
		$$$DEBUGResume

		Set zh(4.5,"render parse")=ptot
		Set zh(4.6,"render output")=otot

		If 'x.stream.EOF() {
			Write "<span id='unfinishedParse'>"
			Do ..WriteStatus($$$ERROR(5001,"Not at end:line="_x.stream.line_":pos="_x.stream.pos_":lastPos="_x.stream.lastPos_":length="_x.stream.length_":"_$EXTRACT(x.stream.input,x.stream.pos,x.stream.lastPos)_"."))
			Write "</span>"
			Do output.AddToIndex(" Unfinished parse","ERROR","unfinishedParse")
			Do output.AddToIndexError(" Unfinished parse","Unfinished parsing")
		}

		Do output.end()

		Set zh(5,"render end")=$ZHOROLOG-zh,zh=$ZHOROLOG

		If forceXref {
			Write "<pre>"
			$$$DEBUGNew(##class(PXW.Tools.Debugger).%New())
			$$$DEBUG("Xref build")
			Set sc=##class(PXW.Xref.Build).Build(%NS,"CLS",ClassName,1,1)
			If $$$ISERR(sc) Do ..WriteStatus(sc)
			$$$DEBUGStop
			Write "</pre>"
		} Else {
			Do ##class(PXW.Xref.Build).Build(%NS,"CLS",ClassName,0)
		}

		Set zh(6,"xref")=$ZHOROLOG-zh,zh=$ZHOROLOG
		Kill element,x,output

	} Else {
		Do ..WriteStatus(sc)
		Do ##class(PXW.Xref.Build).Build(%NS,"CLS",ClassName,forceXref)
	}

	
	If Debug["$TIME" {
		Set s="" For  Set s=$ORDER(%pxwstrings(s),1,n) Quit:s=""  Set %pxwstringsX(n,s)=""
		Write "<pre>" ZWrite %punct,%pxwstrings,%pxwstringsX,%pxw1,%RBCOUNT ZWrite $$$debugObject Write "</pre>"
		Set totaltime=0,totalcalls=0
		Set rs=##clasS(%Library.ResultSet).%New("PXW.Tools.DebugTiming:SelectResults")
		$$$THROWONERROR(sc,rs.%Execute())
		&html<<table filename="Timings.csv">
			<tr><th>ClassName</th><th>MethodName</th><th>TotalTime</th><th>CountOfCalls</th><th>AverageTime</th><th>PercentageOfTime</th></tr>>
		While rs.%Next() {
			Set time=rs.Get("TotalTime"),totaltime=totaltime+time
			Set calls=rs.Get("CountOfCalls"),totalcalls=totalcalls+calls
			Write "<tr>"
			Write "<td>"_..EscapeHTML(rs.Get("ClassName"))_"</td>"
			Write "<td>"_"<a href="""_..HREFTo(rs.Get("ClassName"),rs.Get("MethodName"))_""">"_..EscapeHTML(rs.Get("MethodName"))_"</a>"_"</td>"
			Write "<td style='text-align:right;'>"_$JUSTIFY(time,0,6)_"</td>"
			Write "<td style='text-align:right;'>"_calls_"</td>"
			Write "<td style='text-align:right;'>"_$JUSTIFY(rs.Get("AverageTime"),0,6)_"</td>"
			Write "<td style='text-align:right;'>"_$JUSTIFY(rs.Get("PercentageOfTime"),0,6)_"</td>"
			Write "</tr>",!
		}
		Write "<tr>"
		Write "<td>Total"_"</td>"
		Write "<td>"_"</td>"
		Write "<td style='text-align:right;'>"_$JUSTIFY(totaltime,0,6)_"</td>"
		Write "<td style='text-align:right;'>"_totalcalls_"</td>"
		Write "<td style='text-align:right;'>"_""_"</td>"
		Write "<td style='text-align:right;'>"_""_"</td>"
		Write "</tr>",!
		&html<</table>>
	} Else {
		;w "<pre>" zw %pxwstrings,%pxwstringsX,%pxw1 
		;w !,"$s="_$s
		;w "</pre>"
		
	}
	If Debug="$FILE" {
		ZWrite %pxwdebug
	}

	if Debug["$MON" {
		s file=##class(PXW.Debuggers.BasicToFile).GetDirectory()_"MON_"_ClassName_"_"_$TRANSLATE($ZDATETIME($HOROLOG,3),":- ","")_".csv"
		s io=$io
		o file:"wn"
		s rcount=##class(%Monitor.System.LineByLine).GetRoutineCount()
        f i=1:1:rcount {
            s rtn=##class(%Monitor.System.LineByLine).GetRoutineName(i)
            s rtns(rtn)=i
        }
        s metrics=##class(%Monitor.System.LineByLine).GetMetrics()
        u file w "Rtn,Line,Label,"_metrics_",code",!

        s rtn="",lbl=""
        f  {
            s rtn=$o(rtns(rtn))
            q:rtn=""
        
            s rset=##class(%ResultSet).%New("%Monitor.System.LineByLine:Result") 
            d rset.Execute(rtn) 
            s l=0
            while rset.Next() {
                s l=l+1
                s mondata=rset.GetData(1) 
                s code=$text(@("+"_l_"^"_rtn))
				i $e(code,1)'="",$e(code,1)'=" ",$e(code,1)'=$c(9) {
					s lbl=$p($p($p(code," ",1),$c(9),1),"(",1)
				}
                s line=$lb(rtn,l,lbl)_mondata_$lb(code)
                u file w $listtostring(line,",",2),!
            }
            k rset 
		}
		c file
		u io
		d ##class(%Monitor.System.LineByLine).Stop()
		w "Created file:"_file,!
		d ##class(%Library.File).CopyFile(file,##class(PXW.Debuggers.BasicToFile).GetDirectory()_"MON_Latest.csv")

	}

	;ZWrite %peek
	;zw %atoms
	;d %session.EndSession()
	;zw zh,%RBCOUNT
    ;Write "</pre>"
}

ClassMethod WriteNav(ByRef scratch)
{
	#dim output as PXW.Tools.DEV.HTML.bnf
	Do ..HREFFrom(.class,.path,.instanceclass,.linenumber,,.propertyparam,.formatoptions)
    Write "<a href=# onclick='MakeStringsInteresting(); '>Strings</a>"
    If formatoptions'["NOSQLFORMATTING" {
		Write "<a href="""_..HREFTo(class,path,linenumber,%NS,instanceclass,propertyparam,formatoptions_"NOSQLFORMATTING")_""">No Embedded SQL Formatting</a>",!
	} Else {
		Set off=$REPLACE(formatoptions,"NOSQLFORMATTING","")
		Write "<a href="""_..HREFTo(class,path,linenumber,%NS,instanceclass,propertyparam,off)_""">Embedded SQL Formatting</a>",!
	}
    If formatoptions'["DOCBOOKMODE" {
		Write "<a href="""_..HREFTo(class,path,linenumber,%NS,instanceclass,propertyparam,formatoptions_"DOCBOOKMODE")_""">DocBook Mode</a>",!
	} Else {
		Set off=$REPLACE(formatoptions,"DOCBOOKMODE","")
		Write "<a href="""_..HREFTo(class,path,linenumber,%NS,instanceclass,propertyparam,off)_""">Raw Comment Mode</a>",!
	}
	Write "<a href=# onclick=""HiliteClearAll();"">Clear variable hilites</a>",!

	If $ISOBJECT($GET(scratch)) {
		Set output=scratch
		Write "<hr>"
		If formatoptions["DOCBOOKMODE" {
			While output.NextIndexItemByName(.name,.type,.anchor,.error,.typename) {
				If typename'="" {
					Set bytype(typename,name)=$LISTBUILD(anchor,error)
				}
			}
			Set type=""
			For  {
				Set type=$ORDER(bytype(type))
				Quit:type=""

				Write "<details>"
				Write "<summary>"_..EscapeHTML(type)_"</summary>"
				Set name=""
				For  {
					Set name=$ORDER(bytype(type,name),1,data)
					Quit:name=""
					Set $LISTBUILD(anchor,error)=data
					If error="" {
						Write "<a onclick='HiliteElement("""_anchor_"SPAN"");' class='"_"CDEF"_type_"' href=#"_anchor_">"_..EscapeHTML(name)_"</a>"
					} Else {
						Write "<a onclick='HiliteElement("""_anchor_"SPAN"");' class='"_$$$classError_"' href=#"_anchor_">"_..EscapeHTML(name)_"</a>"
					}
				}
				Write "</details>"
			}
		} Else {
			While output.NextIndexItemByName(.name,.type,.anchor,.error) {
					If error="" {
						Write "<a onclick='HiliteElement("""_anchor_"SPAN"");' class='"_"CDEF"_type_"' href=#"_anchor_">"_..EscapeHTML(name)_"</a>"
					} Else {
						Write "<a onclick='HiliteElement("""_anchor_"SPAN"");' class='"_$$$classError_"' href=#"_anchor_">"_..EscapeHTML(name)_"</a>"
					}
			}
		}
	}

}

ClassMethod methodAName(Name As %String) As %String
{
	Quit "method"_Name
}

ClassMethod propertyAName(Name As %String) As %String
{
	Quit "property"_Name
}

ClassMethod HREFFrom(Output Class As %String, Output Path As %String, Output InstanceClass As %String, Output LineNumber As %Integer, Output Debug As %String, Output PropertyParameter As %String, Output FormatOptions As %String)
{
	#define ReqGet(%name) %request.Get(%name)
	Set Class=$$$ReqGet("C")
	Set Path=$$$ReqGet("P")
	Set InstanceClass=$$$ReqGet("I")
	Set LineNumber=$$$ReqGet("LN")
	Set Debug=$$$ReqGet("DEBUG")
	Set PropertyParameter=$$$ReqGet("PP")
	Set FormatOptions=$$$ReqGet("FO")
}

/// Class=name of base class to display
/// Path=name of properties/methods to follow (eg .race.circuit.name)
/// Caller class is the class that is being displayed (not the class of my code doing the call)
/// PropertyParameter is the name of the parameter from the property definition (eg property x as %String(XMLNAME=xxx); - "XMLNAME" will be in PP)
ClassMethod HREFTo(Class As %String, Path As %String = "", LineNumber As %Integer = "", NameSpace As %String = "", CallerClass As %String = "", PropertyParameter As %String = "", FormatOptions As %String = "") As %String
{
	If NameSpace'="",$DATA(%NS) Set ons=%NS,%NS=NameSpace
	Set href=##super()
	If $DATA(ons) Set %NS=ons
	Set sep="&"
	
	Set cls=$GET(Class),instance=""

	Set package=""
	Set:CallerClass'="" package=$PIECE(CallerClass,".",1,*-1)

	Set cls=##class(PXW.DEV.Dictionary.ClassDefinitionObject).FullClassName(cls,package)

	;$zconvert($zconvert(in,"O",$select($data(charset)#10=1:charset,1:$replace($$$GETIO,"JSML","UTF8"))),"O","URL")
	;s x=$$$URLENCODE(z)

	Set href=href_sep_"C="_$$$URLENCODE(cls),sep="&"
	Set:instance'="" href=href_sep_"I="_$$$URLENCODE(instance),sep="&"
	Set:LineNumber'="" href=href_sep_"LN="_$$$URLENCODE(LineNumber),sep="&"
	Set:PropertyParameter'="" href=href_sep_"PP="_$$$URLENCODE(PropertyParameter),sep="&"
	Set:Path'="" href=href_sep_"P="_$$$URLENCODE(Path),sep="&"
	Set:FormatOptions'="" href=href_sep_"FO="_$$$URLENCODE(FormatOptions),sep="&"

	; must go last
	; always put the bookmark on, because the link to stored procedures is not working correctly yet
	Set href=href_"#bookmark"
	; do not add anything here
	Quit href
}

ClassMethod GetTitle() As %String
{
	Do ..HREFFrom(.class,.name,,,,.pp)

	If class["*" {
		Set method="" 
	} Else {
		Set class=..GetClassToLoad(class,name,,.method,pp)
	} 

	If method'="" {
		Quit class_"||"_method_""
	} Else {
		Quit class
	}
}

ClassMethod WriteClassDir(Class As %String)
{
	Do ##class(PXW.Tools.DEV.Code).WriteCodeList("CLS",Class)
}

/// Write out extra javascript here, the SCRIPT tags are already in place
ClassMethod WriteScripts()
{
	Write "var hiliterun=1;",!
	Write "function HiliteSets(id) {",!
	Write "    var objs=document.getElementsByTagName('span');",!
	Write "    var cls='hiliteSET'+hiliterun;",!
	Write "    var clsf='hiliteGET'+hiliterun;",!
	Write "    var clsd='hiliteDEF'+hiliterun;",!
	Write "    for (var i=0; i<objs.length; i++) {",!
	Write "      if (objs[i].getAttribute('varid')==id) HiliteSetElement(objs[i],cls);",!
	Write "      if (objs[i].getAttribute('fetchid')==id) HiliteSetElement(objs[i],clsf);",! 
	Write "      if (objs[i].getAttribute('defid')==id) HiliteSetElement(objs[i],clsd);",! 
	Write "    }",!
	Write "    hiliterun=hiliterun+1; if (hiliterun>9) hiliterun=1;",!
	Write "}",!

	Write "function HiliteSetElement(ele,newcls) {",!
	Write "    for (var i=0; i<9; i++) {"
	Write "        var cls='hiliteSET'+i;",!
	Write "        var clsf='hiliteGET'+i;",!
	Write "        var clsd='hiliteDEF'+i;",!
	Write "        ele.classList.remove(cls);"
	Write "        ele.classList.remove(clsf);"
	Write "        ele.classList.remove(clsd);"
	Write "    }",!
	Write "    if (newcls!="""") {",!
	Write "        ele.classList.add(newcls);",!
	Write "    }"
	Write "}",!

	Write "function HiliteClearAll() {",!
	Write "    var objs=document.getElementsByTagName('span');",!
	Write "    for (var i=0; i<objs.length; i++) {",!
	Write "      if (objs[i].getAttribute('varid')!="""") HiliteSetElement(objs[i],"""");",!
	Write "      if (objs[i].getAttribute('fetchid')!="""") HiliteSetElement(objs[i],"""");",! 
	Write "      if (objs[i].getAttribute('defid')!="""") HiliteSetElement(objs[i],"""");",! 
	Write "    }",!
	Write "}",!

	Write "function HiliteElement(id) {",!
	Write "    var obj=document.getElementById(id);",!
	Write "    obj.className='hilite';",!
	Write "}",!


	Write "function MakeStringsInteresting() {",!
	Write "    var objs=document.getElementsByTagName('span');",!
	Write "    var clsOFF='unInteresting'",!
	Write "    var clsHALF='quiteInteresting'",!
	Write "    var clsON='veryInteresting'",!
	Write "    for (var i=0; i<objs.length; i++) {",!
	Write "      if (objs[i].className=='EmbeddedCOS') {",!
	Write "          objs[i].className=objs[i].className+' '+clsOFF; //",!
	Write "      }",!
	Write "      if (objs[i].className=='EmbeddedPython') {",!
	Write "          objs[i].className=objs[i].className+' '+clsOFF; //",!
	Write "      }",!
	Write "      if (objs[i].className=='"_$$$classString_"') {",!
	Write "          objs[i].className=objs[i].className+' '+clsON; //",! 
	Write "      }",!
	Write "      if (objs[i].className=='whitespace') {",!
	Write "          objs[i].className=objs[i].className+' '+clsHALF; //",! 
	Write "      }",!
	Write "      if (objs[i].className=='hiddencopy') {",!
	Write "          objs[i].className='unhiddencopy';",! 
	Write "      }",!
	Write "    }",!
	Write "}",!

	Write "",!
	Write "function flipComments(commentid) {",!
	Write "    var html=document.getElementById(commentid+""HTML"");",!
	Write "    var text=document.getElementById(commentid+""Text"");",!
	Write "    if (html.style.display=='none') {",!
	Write "        html.style.display='block';",!
	Write "        text.style.display='none';",!
	Write "    } else {",!
	Write "        html.style.display='none';",!
	Write "        text.style.display='block';",!
	Write "    }",!
	Write "}",!
	Write "",! 

  /*
	write "function showUndefs() {",!
	write "		for (var s=0; s<document.styleSheets.length; s++) {",!
	write "			var ss=document.styleSheets[s];",!
	write "			var rules;",!
	write "			if (ss.rules) rules=ss.rules;",!
	write "			if (ss.cssRules) rules=ss.cssRules;",!
	write "			for (var r=0; r<rules.length; r++) {",!
	write "				var rule=rules[r];",!
	write "				if (rule.selectorText) {",!
	write "					if (rule.selectorText=='.unset') rule.style.backgroundColor='darkcyan';",!
	write "				}",!
	write "			}",!
	write "		}",!
	write "	}",!

	write "function showTypos() {",!
	write "		for (var s=0; s<document.styleSheets.length; s++) {",!
	write "			var ss=document.styleSheets[s];",!
	write "			var rules;",!
	write "			if (ss.rules) rules=ss.rules;",!
	write "			if (ss.cssRules) rules=ss.cssRules;",!
	write "			for (var r=0; r<rules.length; r++) {",!
	write "				var rule=rules[r];",!
	write "				if (rule.selectorText) {",!
	write "					if (rule.selectorText.indexOf('.typo')>-1) rule.style.backgroundColor='#F0E0C0';",!
	write "				}",!
	write "			}",!
	write "		}",!
	write "	}",!

	write "function showSubscripts() {",!
	write "		for (var s=0; s<document.styleSheets.length; s++) {",!
	write "			var ss=document.styleSheets[s];",!
	write "			var rules;",!
	write "			if (ss.rules) rules=ss.rules;",!
	write "			if (ss.cssRules) rules=ss.cssRules;",!
	write "			for (var r=0; r<rules.length; r++) {",!
	write "				var rule=rules[r];",!
	write "				if (rule.selectorText) {",!
	write "					if (rule.selectorText=='.subscript') rule.style.backgroundColor='pink';",!
	write "				}",!
	write "			}",!
	write "		}",!
	write "	}",!

	&js<
	function AutoIndent() {
		var objs=document.getElementsByTagName('span');
	    for (var i=0; i!=objs.length; i++) {
		    var indent=objs[i].getAttribute('indent');
		    if ((indent!='')&&(indent!=null)) {
			    var str="";
			    for (var j=0; j!=parseInt(indent); j++) str=str+"&nbsp;&nbsp;&nbsp;&nbsp;";
			    objs[i].innerHTML=str;
		    }
	    }
	}
	>
	*/
}

/// Write out extra styles here, the STYLE tags are already in place
ClassMethod WriteStyles()
{
	&html<
		.hiddencopy { display:none; }
		.unhiddencopy { display:inline; color:silver; font-size:0.8em; }
	>
}

}
