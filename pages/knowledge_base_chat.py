import streamlit as st
import streamlit.components.v1 as components

st.write("\n")
st.write("\n")
# Improved HTML with CSS for better layout
html_code = """
    <div style="
        display: flex; 
        justify-content: center; 
        align-items: center; 
        height: 90vh; 
    ">
        <div style="


        ">
            <script async type='module' src='https://interfaces.zapier.com/assets/web-components/zapier-interfaces/zapier-interfaces.esm.js'></script>
            <zapier-interfaces-chatbot-embed 
                is-popup='false' 
                chatbot-id='cmg92dwbf000hvp3yzhcbt5l2' 
                height='550px' 
                width='20000px'>
            </zapier-interfaces-chatbot-embed>
        </div>
    </div>
    """

# Embed the HTML in Streamlit
components.html(html_code, height=600, width=20000, scrolling=False)