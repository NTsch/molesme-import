<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:cei="http://www.cei.lmu.de"
    exclude-result-prefixes="cei">

  <xsl:output method="xml" indent="yes" encoding="UTF-8"/>

  <!-- ===== Per-collection defaults (override per import run) ===== -->
  <xsl:param name="defaultSettlement" select="'Dijon'"/>
  <xsl:param name="defaultArch"       select="'Archives départementales de la Côte-d''Or'"/>
  <xsl:param name="defaultArchFond"   select="'7 H. - Abbaye bénédictine Notre-Dame de Molesme'"/>
  <xsl:param name="collectionPhysDesc" select="''"/>
  <!-- ============================================================ -->

  <!-- ========== Root ========== -->
  <xsl:template match="/">
    <cei:text type="collection">
      <xsl:apply-templates select="
        *[local-name()='ead']/*[local-name()='eadheader']/*[local-name()='eadid']
        | *[local-name()='ead']/*[local-name()='archdesc']/*[local-name()='did']/*[local-name()='unitid']
        " mode="idno"/>
      <xsl:apply-templates select="*[local-name()='ead']/*[local-name()='archdesc']" mode="collection"/>
      <xsl:apply-templates select="
        *[local-name()='ead']/*[local-name()='archdesc']//*[local-name()='c'][not(ancestor::*[local-name()='c'])]
        " mode="component"/>
    </cei:text>
  </xsl:template>

  <!-- ========== idno ========== -->
  <xsl:template match="*" mode="idno">
    <cei:idno><xsl:value-of select="normalize-space(.)"/></cei:idno>
  </xsl:template>
  <xsl:template match="@id" mode="idno">
    <cei:idno><xsl:value-of select="."/></cei:idno>
  </xsl:template>

  <!-- ========== Collection-level chDesc ========== -->
  <xsl:template match="*[local-name()='archdesc']" mode="collection">
    <cei:chDesc>
      <xsl:apply-templates select="*[local-name()='did']/*[local-name()='unitdate'][1]" mode="issued"/>

      <xsl:call-template name="emitAbstract">
        <xsl:with-param name="ctx" select="."/>
      </xsl:call-template>

      <xsl:call-template name="emitPhysDesc">
        <xsl:with-param name="ctx"      select="."/>
        <xsl:with-param name="useParam" select="true()"/>
      </xsl:call-template>

      <xsl:call-template name="emitRepositoryOnly">
        <xsl:with-param name="ctx" select="."/>
      </xsl:call-template>

      <xsl:apply-templates select="
        *[local-name()='bioghist']
        | *[local-name()='arrangement']
        | *[local-name()='odd']
        " mode="diplo"/>

      <xsl:apply-templates select="
        *[local-name()='did']/*[local-name()='langmaterial'][1]
        | *[local-name()='langmaterial'][1]
        " mode="lang"/>

      <xsl:apply-templates select="
        *[local-name()='bibliography']
        | *[local-name()='did']/*[local-name()='bibliography']
        " mode="biblio"/>

      <xsl:apply-templates select="*[local-name()='controlaccess']" mode="control"/>
    </cei:chDesc>
  </xsl:template>

  <!-- ========== Component <c> -> cei:text type="charter" ========== -->
  <xsl:template match="*[local-name()='c']" mode="component">
    <cei:text type="charter">
      <xsl:apply-templates select="*[local-name()='did']/*[local-name()='unitid']" mode="idno"/>
      <cei:body>
        <cei:chDesc>
          <xsl:apply-templates select="*[local-name()='did']/*[local-name()='unitdate'][1]" mode="issued"/>

          <xsl:call-template name="emitAbstract">
            <xsl:with-param name="ctx" select="."/>
          </xsl:call-template>

          <xsl:call-template name="emitPhysDesc">
            <xsl:with-param name="ctx"      select="."/>
            <xsl:with-param name="useParam" select="false()"/>
          </xsl:call-template>

          <xsl:call-template name="emitArchIdentifier">
            <xsl:with-param name="ctx" select="."/>
          </xsl:call-template>

          <xsl:apply-templates select="
            *[local-name()='bioghist']
            | *[local-name()='arrangement']
            | *[local-name()='odd']
            " mode="diplo"/>

          <xsl:apply-templates select="
            *[local-name()='did']/*[local-name()='langmaterial'][1]
            | *[local-name()='langmaterial'][1]
            " mode="lang"/>

          <xsl:apply-templates select="
            *[local-name()='bibliography']
            | *[local-name()='did']/*[local-name()='bibliography']
            " mode="biblio"/>

          <xsl:apply-templates select="*[local-name()='controlaccess']" mode="control"/>
        </cei:chDesc>
      </cei:body>

      <!-- See the schema note in the accompanying message: nesting cei:text
           inside cei:text does not validate. Replace this with
           cei:group-wrapping, or split each charter into its own file. -->
      <xsl:apply-templates select="*[local-name()='c']" mode="component"/>
    </cei:text>
  </xsl:template>

  <!-- ========== Abstract ========== -->
  <xsl:template name="emitAbstract">
    <xsl:param name="ctx"/>
    <xsl:variable name="title" select="normalize-space(
      $ctx/*[local-name()='did']/*[local-name()='unittitle'])"/>
    <xsl:variable name="extra" select="normalize-space(
      $ctx/*[local-name()='did']/*[local-name()='abstract']
      | $ctx/*[local-name()='scopecontent'])"/>
    <cei:abstract>
      <xsl:choose>
        <xsl:when test="$title != '' or $extra != ''">
          <xsl:value-of select="$title"/>
          <xsl:if test="$extra != ''">
            <xsl:if test="$title != ''"><xsl:text> — </xsl:text></xsl:if>
            <xsl:value-of select="$extra"/>
          </xsl:if>
        </xsl:when>
        <xsl:otherwise>Sans titre</xsl:otherwise>
      </xsl:choose>
    </cei:abstract>
  </xsl:template>

  <!-- ========== Physdesc ========== -->
  <xsl:template name="emitPhysDesc">
    <xsl:param name="ctx"/>
    <xsl:param name="useParam" select="false()"/>
    <xsl:variable name="src" select="normalize-space(
      $ctx/*[local-name()='did']/*[local-name()='physdesc'])"/>
    <xsl:choose>
      <xsl:when test="$useParam and $collectionPhysDesc != ''">
        <cei:physicalDesc><xsl:value-of select="$collectionPhysDesc"/></cei:physicalDesc>
      </xsl:when>
      <xsl:when test="$src != ''">
        <cei:physicalDesc><xsl:value-of select="$src"/></cei:physicalDesc>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- ========== Repository (collection level) ========== -->
  <xsl:template name="emitRepositoryOnly">
    <xsl:param name="ctx"/>
    <xsl:variable name="repo" select="normalize-space(
      $ctx/*[local-name()='did']/*[local-name()='repository'])"/>
    <xsl:if test="$repo != ''">
      <cei:archIdentifier>
        <cei:repository><xsl:value-of select="$repo"/></cei:repository>
      </cei:archIdentifier>
    </xsl:if>
  </xsl:template>

  <!-- ========== Full archIdentifier (component level) ========== -->
  <xsl:template name="emitArchIdentifier">
    <xsl:param name="ctx"/>
    <xsl:variable name="repo" select="normalize-space(
      $ctx/*[local-name()='did']/*[local-name()='repository'])"/>
    <cei:archIdentifier>
      <cei:settlement><xsl:value-of select="$defaultSettlement"/></cei:settlement>
      <cei:arch>
        <xsl:choose>
          <xsl:when test="$repo != ''"><xsl:value-of select="$repo"/></xsl:when>
          <xsl:otherwise><xsl:value-of select="$defaultArch"/></xsl:otherwise>
        </xsl:choose>
      </cei:arch>
      <cei:archFond><xsl:value-of select="$defaultArchFond"/></cei:archFond>
      <xsl:if test="normalize-space($ctx/*[local-name()='did']/*[local-name()='unitid'])">
        <cei:idno><xsl:value-of select="normalize-space(
          $ctx/*[local-name()='did']/*[local-name()='unitid'])"/></cei:idno>
      </xsl:if>
    </cei:archIdentifier>
  </xsl:template>

  <!-- ========== Diplomatic analysis (seal is special-cased) ========== -->
  <xsl:template match="
    *[local-name()='bioghist']
    | *[local-name()='scopecontent']
    | *[local-name()='arrangement']
    | *[local-name()='odd']
    " mode="diplo">
    <xsl:choose>
      <xsl:when test="local-name()='odd' and @type='seal'">
        <cei:seal><xsl:value-of select="normalize-space(.)"/></cei:seal>
      </xsl:when>
      <xsl:when test="normalize-space(.)">
        <cei:diplomaticAnalysis>
          <xsl:value-of select="normalize-space(.)"/>
        </cei:diplomaticAnalysis>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- ========== Language ========== -->
  <xsl:template match="*[local-name()='langmaterial']" mode="lang">
    <xsl:if test="normalize-space(.)">
      <cei:lang><xsl:value-of select="normalize-space(.)"/></cei:lang>
    </xsl:if>
  </xsl:template>

  <!-- ========== Bibliography ========== -->
  <xsl:template match="*[local-name()='bibliography']" mode="biblio">
    <xsl:if test="normalize-space(.)">
      <cei:bibliography>
        <xsl:choose>

          <!-- Structured <bibl> entries -->
          <xsl:when test="*[local-name()='bibl']">
            <xsl:for-each select="*[local-name()='bibl']">
              <cei:bibl>
                <xsl:choose>
                  <xsl:when test="
                    *[local-name()='author']   or *[local-name()='title']
                    or *[local-name()='date']  or *[local-name()='publisher']
                    or *[local-name()='pubplace']">
                    <xsl:if test="*[local-name()='author']">
                      <cei:author><xsl:value-of select="normalize-space(
                        *[local-name()='author'])"/></cei:author>
                    </xsl:if>
                    <xsl:if test="*[local-name()='title']">
                      <cei:title><xsl:value-of select="normalize-space(
                        *[local-name()='title'])"/></cei:title>
                    </xsl:if>
                    <xsl:if test="*[local-name()='pubplace']">
                      <cei:pubPlace><xsl:value-of select="normalize-space(
                        *[local-name()='pubplace'])"/></cei:pubPlace>
                    </xsl:if>
                    <xsl:if test="*[local-name()='publisher']">
                      <cei:publisher><xsl:value-of select="normalize-space(
                        *[local-name()='publisher'])"/></cei:publisher>
                    </xsl:if>
                    <xsl:if test="*[local-name()='date']">
                      <cei:date><xsl:value-of select="normalize-space(
                        *[local-name()='date'])"/></cei:date>
                    </xsl:if>
                    <xsl:if test="*[local-name()='biblscope']">
                      <cei:biblScope><xsl:value-of select="normalize-space(
                        *[local-name()='biblscope'])"/></cei:biblScope>
                    </xsl:if>
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:value-of select="normalize-space(.)"/>
                  </xsl:otherwise>
                </xsl:choose>
              </cei:bibl>
            </xsl:for-each>
          </xsl:when>

          <!-- Paragraph-based entries -->
          <xsl:when test="*[local-name()='p']">
            <xsl:for-each select="*[local-name()='p']">
              <cei:bibl><xsl:value-of select="normalize-space(.)"/></cei:bibl>
            </xsl:for-each>
          </xsl:when>

          <!-- Raw text fallback -->
          <xsl:otherwise>
            <cei:bibl><xsl:value-of select="normalize-space(.)"/></cei:bibl>
          </xsl:otherwise>
        </xsl:choose>
      </cei:bibliography>
    </xsl:if>
  </xsl:template>

  <!-- ========== controlaccess -> names / places ========== -->
  <xsl:template match="*[local-name()='controlaccess']" mode="control">
    <xsl:apply-templates select="
      *[local-name()='persname']
      | *[local-name()='corpname']
      | *[local-name()='famname']
      | *[local-name()='geogname']
      " mode="control"/>
  </xsl:template>

  <xsl:template match="
    *[local-name()='persname']
    | *[local-name()='corpname']
    | *[local-name()='famname']
    " mode="control">
    <xsl:if test="normalize-space(.)">
      <cei:persName><xsl:value-of select="normalize-space(.)"/></cei:persName>
    </xsl:if>
  </xsl:template>

  <xsl:template match="*[local-name()='geogname']" mode="control">
    <xsl:if test="normalize-space(.)">
      <cei:placeName><xsl:value-of select="normalize-space(.)"/></cei:placeName>
    </xsl:if>
  </xsl:template>

  <!-- ========== Date ========== -->
  <xsl:template match="*[local-name()='unitdate']" mode="issued">
    <cei:issued>
      <xsl:choose>
        <xsl:when test="@normal and contains(@normal, '/')">
          <cei:dateRange>
            <xsl:attribute name="from">
              <xsl:call-template name="date8">
                <xsl:with-param name="d" select="substring-before(@normal, '/')"/>
              </xsl:call-template>
            </xsl:attribute>
            <xsl:attribute name="to">
              <xsl:call-template name="date8">
                <xsl:with-param name="d" select="substring-after(@normal, '/')"/>
                <xsl:with-param name="end" select="true()"/>
              </xsl:call-template>
            </xsl:attribute>
          </cei:dateRange>
        </xsl:when>
        <xsl:when test="@normal">
          <cei:date>
            <xsl:attribute name="value">
              <xsl:call-template name="date8">
                <xsl:with-param name="d" select="@normal"/>
              </xsl:call-template>
            </xsl:attribute>
            <xsl:value-of select="normalize-space(.)"/>
          </cei:date>
        </xsl:when>
        <xsl:otherwise>
          <cei:date><xsl:value-of select="normalize-space(.)"/></cei:date>
        </xsl:otherwise>
      </xsl:choose>
    </cei:issued>
  </xsl:template>

  <xsl:template name="date8">
    <xsl:param name="d"/>
    <xsl:param name="end" select="false()"/>
    <xsl:choose>
      <xsl:when test="string-length($d) = 8"><xsl:value-of select="$d"/></xsl:when>
      <xsl:when test="string-length($d) = 6"><xsl:value-of select="concat($d, '01')"/></xsl:when>
      <xsl:when test="string-length($d) = 4">
        <xsl:choose>
          <xsl:when test="$end"><xsl:value-of select="concat($d, '1231')"/></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($d, '0101')"/></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$d"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- ========== Suppressors ========== -->
  <xsl:template match="text()" mode="idno"/>
  <xsl:template match="text()" mode="collection"/>
  <xsl:template match="text()" mode="component"/>
  <xsl:template match="text()" mode="issued"/>
  <xsl:template match="text()" mode="diplo"/>
  <xsl:template match="text()" mode="lang"/>
  <xsl:template match="text()" mode="biblio"/>
  <xsl:template match="text()" mode="control"/>

</xsl:stylesheet>