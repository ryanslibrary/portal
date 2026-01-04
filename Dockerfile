import streamlit as st
from datetime import date, timedelta
from reportlab.lib.pagesizes import A4
from reportlab.lib import colors
from reportlab.lib.units import inch, mm
from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer, Image
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_LEFT, TA_RIGHT, TA_CENTER
from reportlab.pdfgen import canvas
import io
import os

# Initialize session state
if 'invoice_number' not in st.session_state:
    st.session_state.invoice_number = 1

if 'line_items' not in st.session_state:
    st.session_state.line_items = []

# Hardcoded company information
COMPANY_INFO = {
    'name': 'Burleigh Electrical Services',
    'address': '21 Hill View Road',
    'city': 'Hildenborough',
    'postcode': 'TN11 9DB',
    'phone': '07886 067085',
    'account_name': 'Ryan Bureigh',
    'sort_code': '60-19-02',
    'account_number': '12345678',
    'logo_path': 'IMG_3501.PNG'
}

st.set_page_config(page_title="Invoice Generator", layout="wide")

st.title("⚡ Burleigh Electrical - Invoice Generator")

# Check if logo exists
logo_exists = os.path.exists(COMPANY_INFO['logo_path'])
if logo_exists:
    st.sidebar.success(f"✅ Logo found: {COMPANY_INFO['logo_path']}")
    st.sidebar.image(COMPANY_INFO['logo_path'], width=200)
else:
    st.sidebar.warning(f"⚠️ Logo not found: {COMPANY_INFO['logo_path']}")
    st.sidebar.info("Place IMG_3501.PNG in the same folder as this script")

st.sidebar.divider()
st.sidebar.subheader("📋 Company Details")
st.sidebar.text(COMPANY_INFO['name'])
st.sidebar.text(COMPANY_INFO['address'])
st.sidebar.text(COMPANY_INFO['city'])
st.sidebar.text(COMPANY_INFO['postcode'])
st.sidebar.text(f"Tel: {COMPANY_INFO['phone']}")

st.markdown("---")
st.subheader("✏️ Invoice Details")

# Main invoice section - Custom fields
col1, col2 = st.columns(2)

with col1:
    st.markdown("**Client Information**")
    client_name = st.text_input("Client Name", "", placeholder="e.g., Coreen Mckenzie")
    client_address = st.text_area("Client Address (Optional)", "", placeholder="Client address if needed")

with col2:
    st.markdown("**Invoice Information**")
    reference = st.text_input("Reference/Job Address", "", placeholder="e.g., 19B Bower Rd")
    invoice_date = st.date_input("Invoice Date", date.today())
    
    # Invoice number with override option
    col_inv_display, col_inv_override = st.columns([2, 1])
    with col_inv_display:
        st.info(f"**Invoice Number:** INV-{st.session_state.invoice_number:04d}")
    with col_inv_override:
        if st.button("✏️ Override", use_container_width=True):
            st.session_state.show_override = not st.session_state.get('show_override', False)
    
    if st.session_state.get('show_override', False):
        new_invoice_num = st.number_input("Set Invoice Number", min_value=1, value=st.session_state.invoice_number, step=1)
        if st.button("✅ Apply New Number"):
            st.session_state.invoice_number = new_invoice_num
            st.session_state.show_override = False
            st.success(f"Invoice number updated to INV-{new_invoice_num:04d}")
            st.rerun()

st.divider()

# Line Items Section
st.subheader("📝 Invoice Items")

col_desc, col_qty, col_rate, col_btn = st.columns([4, 1, 1.5, 0.8])

with col_desc:
    item_description = st.text_input("Description", key="desc", placeholder="e.g., Call Out, Light Switch")
with col_qty:
    item_quantity = st.number_input("Qty", min_value=0.0, value=1.0, step=1.0, key="qty")
with col_rate:
    item_rate = st.number_input("Amount (£)", min_value=0.0, value=0.0, step=0.5, key="rate")
with col_btn:
    st.write("")
    if st.button("➕ Add", use_container_width=True):
        if item_description and item_rate > 0:
            st.session_state.line_items.append({
                'description': item_description,
                'quantity': item_quantity,
                'amount': item_rate
            })
            st.rerun()

# Display current line items
if st.session_state.line_items:
    st.write("### Current Items")
    for idx, item in enumerate(st.session_state.line_items):
        cols = st.columns([4, 1, 1.5, 0.8])
        cols[0].write(item['description'])
        cols[1].write(f"{int(item['quantity'])}")
        cols[2].write(f"**£{item['amount']:.2f}**")
        if cols[3].button("🗑️", key=f"del_{idx}"):
            st.session_state.line_items.pop(idx)
            st.rerun()
    
    # Calculate total
    total = sum(item['amount'] for item in st.session_state.line_items)
    
    st.divider()
    
    # Display total
    total_col1, total_col2 = st.columns([3, 1])
    with total_col2:
        st.markdown(f"### **Total: £{total:.2f}**")

st.divider()

# Custom canvas to add black background
class BlackBackgroundCanvas(canvas.Canvas):
    def __init__(self, *args, **kwargs):
        canvas.Canvas.__init__(self, *args, **kwargs)
        
    def showPage(self):
        self.setFillColor(colors.black)
        self.rect(0, 0, A4[0], A4[1], fill=1, stroke=0)
        canvas.Canvas.showPage(self)

# Generate PDF function matching the Word doc exactly
def generate_pdf(client_name, client_address, invoice_num, 
                invoice_date, reference, line_items):
    buffer = io.BytesIO()
    
    # Create black background
    c = canvas.Canvas(buffer, pagesize=A4)
    c.setFillColor(colors.black)
    c.rect(0, 0, A4[0], A4[1], fill=1, stroke=0)
    c.save()
    buffer.seek(0)
    
    # Now create document on top
    buffer = io.BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4, 
                           topMargin=20*mm, bottomMargin=20*mm,
                           leftMargin=20*mm, rightMargin=20*mm)
    elements = []
    styles = getSampleStyleSheet()
    
    # White text styles for black background
    white_style = ParagraphStyle(
        'White',
        parent=styles['Normal'],
        fontSize=9,
        textColor=colors.white,
        leading=11,
    )
    
    white_bold = ParagraphStyle(
        'WhiteBold',
        parent=styles['Normal'],
        fontSize=9,
        textColor=colors.white,
        fontName='Helvetica-Bold',
        leading=11,
    )
    
    white_title = ParagraphStyle(
        'WhiteTitle',
        parent=styles['Normal'],
        fontSize=32,
        textColor=colors.white,
        fontName='Helvetica',
        alignment=TA_RIGHT,
        leading=36,
    )
    
    # Header with logo and "Invoice" title
    header_data = []
    if os.path.exists(COMPANY_INFO['logo_path']):
        try:
            img = Image(COMPANY_INFO['logo_path'], width=80*mm, height=60*mm, kind='proportional')
            header_data.append([img, Paragraph("Invoice", white_title)])
        except:
            header_data.append([Paragraph("", white_style), Paragraph("Invoice", white_title)])
    else:
        header_data.append([Paragraph("", white_style), Paragraph("Invoice", white_title)])
    
    header_table = Table(header_data, colWidths=[100*mm, 70*mm])
    header_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('ALIGN', (0, 0), (0, 0), 'LEFT'),
        ('ALIGN', (1, 0), (1, 0), 'RIGHT'),
        ('LEFTPADDING', (0, 0), (0, 0), -20),
        ('RIGHTPADDING', (1, 0), (1, 0), 0),
    ]))
    
    elements.append(header_table)
    elements.append(Spacer(1, 10*mm))
    
    # Invoice Date and Invoice Number
    date_info = f"<b>Invoice Date:</b> {invoice_date.strftime('%d-%m-%Y')}"
    number_info = f"<b>Invoice Number:</b> INV-{invoice_num:04d}"
    
    date_table = Table([
        [Paragraph(date_info, white_bold), Paragraph(number_info, white_bold)]
    ], colWidths=[85*mm, 85*mm])
    
    date_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('ALIGN', (0, 0), (0, 0), 'LEFT'),
        ('ALIGN', (1, 0), (1, 0), 'RIGHT'),
    ]))
    
    elements.append(date_table)
    elements.append(Spacer(1, 12*mm))
    
    # Bill To and Bill From section
    bill_to_text = f"<b>Bill To:</b><br/><br/>{client_name}"
    if client_address:
        bill_to_text += f"<br/>{client_address.replace(chr(10), '<br/>') }"
    
    bill_from_text = f"<b>Bill From:</b><br/><br/>{COMPANY_INFO['name']}<br/>{COMPANY_INFO['address']}<br/>{COMPANY_INFO['city']}<br/>{COMPANY_INFO['postcode']}<br/><br/>Tel: {COMPANY_INFO['phone']}"
    
    bill_table = Table([
        [Paragraph(bill_to_text, white_style), Paragraph(bill_from_text, white_style)]
    ], colWidths=[85*mm, 85*mm])
    
    bill_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('ALIGN', (0, 0), (0, 0), 'LEFT'),
        ('ALIGN', (1, 0), (1, 0), 'LEFT'),
    ]))
    
    elements.append(bill_table)
    elements.append(Spacer(1, 12*mm))
    
    # Items table
    table_style_header = ParagraphStyle(
        'TableHeader',
        parent=styles['Normal'],
        fontSize=9,
        textColor=colors.white,
        fontName='Helvetica-Oblique',
        leading=11,
    )
    
    table_style_data = ParagraphStyle(
        'TableData',
        parent=styles['Normal'],
        fontSize=9,
        textColor=colors.white,
        fontName='Helvetica',
        leading=11,
    )
    
    data = [[Paragraph("Description", table_style_header), 
             Paragraph("Quantity", table_style_header), 
             Paragraph("Amount", table_style_header)]]
    
    for item in line_items:
        data.append([
            Paragraph(item['description'], table_style_data),
            Paragraph(str(int(item['quantity'])), table_style_data),
            Paragraph(f"£{item['amount']:.2f}", table_style_data)
        ])
    
    # Calculate total
    total = sum(item['amount'] for item in line_items)
    
    # Create items table
    item_table = Table(data, colWidths=[100*mm, 35*mm, 35*mm])
    
    item_table.setStyle(TableStyle([
        ('ALIGN', (0, 0), (0, -1), 'LEFT'),
        ('ALIGN', (1, 0), (1, -1), 'CENTER'),
        ('ALIGN', (2, 0), (2, -1), 'RIGHT'),
        ('GRID', (0, 0), (-1, -1), 1, colors.white),
        ('TOPPADDING', (0, 0), (-1, -1), 8),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
        ('LEFTPADDING', (0, 0), (-1, -1), 10),
        ('RIGHTPADDING', (0, 0), (-1, -1), 10),
    ]))
    
    elements.append(item_table)
    
    # Total row - separate table with thicker border
    total_style = ParagraphStyle(
        'Total',
        parent=styles['Normal'],
        fontSize=10,
        textColor=colors.white,
        fontName='Helvetica-BoldOblique',
        leading=12,
    )
    
    total_table = Table([
        [Paragraph("Total:", total_style), Paragraph("", total_style), Paragraph(f"£{total:.2f}", total_style)]
    ], colWidths=[100*mm, 35*mm, 35*mm])
    
    total_table.setStyle(TableStyle([
        ('ALIGN', (0, 0), (0, 0), 'LEFT'),
        ('ALIGN', (2, 0), (2, 0), 'RIGHT'),
        ('BOX', (0, 0), (-1, -1), 2, colors.white),
        ('TOPPADDING', (0, 0), (-1, -1), 8),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
        ('LEFTPADDING', (0, 0), (-1, -1), 10),
        ('RIGHTPADDING', (0, 0), (-1, -1), 10),
    ]))
    
    elements.append(total_table)
    elements.append(Spacer(1, 10*mm))
    
    # Bank details
    bank_text = f"<b>Account name:</b> {COMPANY_INFO['account_name']}<br/><b>Sort Code:</b> {COMPANY_INFO['sort_code']}<br/><b>Account Number:</b> {COMPANY_INFO['account_number']}"
    elements.append(Paragraph(bank_text, white_style))
    elements.append(Spacer(1, 6*mm))
    
    # Reference
    ref_text = f"<b>Reference:</b> {reference}"
    elements.append(Paragraph(ref_text, white_style))
    elements.append(Spacer(1, 8*mm))
    
    # Terms
    terms_text = "<b>Terms: Due Within 14 Days</b>"
    elements.append(Paragraph(terms_text, white_style))
    elements.append(Spacer(1, 12*mm))
    
    # Footer
    footer_style = ParagraphStyle(
        'Footer',
        parent=styles['Normal'],
        fontSize=10,
        textColor=colors.white,
        alignment=TA_CENTER,
        fontName='Helvetica',
    )
    elements.append(Paragraph("Thank you for your business!", footer_style))
    
    # Build with black background
    def add_black_background(canvas, doc):
        canvas.saveState()
        canvas.setFillColor(colors.black)
        canvas.rect(0, 0, A4[0], A4[1], fill=1, stroke=0)
        canvas.restoreState()
    
    doc.build(elements, onFirstPage=add_black_background, onLaterPages=add_black_background)
    buffer.seek(0)
    return buffer

# Generate and Download buttons
col_gen, col_clear = st.columns(2)

with col_gen:
    if st.button("📥 Generate Invoice PDF", type="primary", use_container_width=True):
        if client_name and reference and st.session_state.line_items:
            pdf_buffer = generate_pdf(
                client_name, client_address,
                st.session_state.invoice_number, invoice_date, reference,
                st.session_state.line_items
            )
            
            st.download_button(
                label="⬇️ Download Invoice PDF",
                data=pdf_buffer,
                file_name=f"Invoice_{st.session_state.invoice_number:04d}_{reference.replace(' ', '_').replace('/', '-')}.pdf",
                mime="application/pdf",
                use_container_width=True
            )
            
            # Increment invoice number
            st.session_state.invoice_number += 1
            st.success(f"✅ Invoice generated! Next invoice will be INV-{st.session_state.invoice_number:04d}")
        else:
            st.error("❌ Please fill in client name, reference, and add at least one line item.")

with col_clear:
    if st.button("🔄 Clear Invoice Items", use_container_width=True):
        st.session_state.line_items = []
        st.rerun()