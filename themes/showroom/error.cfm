<!--- A server error: a short apology and the phone number. --->
<cfoutput>
#dp.partial("page-head", { title: "Something Went Wrong", intro: "This page could not be shown just now. Please try again in a moment.", trail: [] })#
<section class="section">
  <div class="container empty-state">
    <p>If it keeps happening, call us at #trim(dp.app().hooks.doShortcodes(" [sr_phone]"))#.</p>
    <p class="section-more"><a class="btn btn--dark" href="#dp.link('/')#">Back to the home page</a></p>
  </div>
</section>
</cfoutput>
