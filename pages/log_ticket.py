from datetime import date

import requests
import streamlit as st
import asana
from asana.api import projects_api


# --- ASANA SETUP ---
ASANA_PAT = "2/1125336412773364/1209986446003260:ccebd3cca1b47c8fb8e64ed55791ea60"
PROJECT_ID = '1209986133925944'
WORKSPACE_ID = '9373951943924'


# Configure the API client
configuration = asana.Configuration()  # Initialize the configuration object
configuration.access_token = ASANA_PAT  # Set the access token
api_client = asana.ApiClient(configuration)  # Create the API client using the configuration
tasks_api = asana.TasksApi(api_client)


# # Step 2: Initialize the Sections API
# sections_api = asana.SectionsApi(api_client)
# projects_api = asana.ProjectsApi(api_client)
#
# sections = sections_api.get_sections_for_project(PROJECT_ID, opts={})
# project = projects_api.get_project(PROJECT_ID, opts={})
#
# # Step 5: Print Sections
# print("Sections:")
# for section in sections:
#     print(f"{section['name']} - {section['gid']}")
#
# # Step 6: Retrieve and print custom field from 'custom_field_settings'
# print("\nCustom Fields:")
# if 'custom_field_settings' in project:
#     for custom_field_setting in project['custom_field_settings']:
#         custom_field = custom_field_setting['custom_field']
#         print(f"Custom Field Name: {custom_field['name']} - ID: {custom_field['gid']}")
#         # Display enum options (if any)
#         if 'enum_options' in custom_field:
#             for option in custom_field['enum_options']:
#                 print(f"   Option Name: {option['name']} - ID: {option['gid']} (Color: {option['color']})")
#
# print("Full Project Data:")
# print(project)


# --- STREAMLIT FORM ---


# Define custom field GIDs for Feedback and Bug

FEEDBACK_GID = "1209986713225004"
BUG_GID = "1209986713225005"

st.markdown("<h1 style='text-align: center;'>Send Feedback / Report An Issue</h1>", unsafe_allow_html=True)

st.write('\n')
st.write('\n')
st.write('\n')

with st.form('feedback',clear_on_submit=True,border=False):

    summary = st.text_input("*Summary")
    date_created = st.date_input("*Date", value=date.today())

    type = st.selectbox("*Select Type:",index=None, options=['Feedback', 'Bug'])
    description = st.text_area("*Description")

    st.write("\n")
    st.write("\n")

    if st.form_submit_button("Submit", use_container_width=True):
        # Validation checks
        if not summary:
            st.error("Summary required")
        elif not description:
            st.error("Description required")
        elif type == 'Please select one...':
            st.error("Please select a valid type ")
        else:
            try:
                # Use the summary as the task name
                task_name = summary if summary else f"{type} submitted on {date_created.strftime('%Y-%m-%d')}"
                notes =f"Description:\n{description}"

                # custom field value based on the user input
                if type == 'Feedback':
                    type_value = FEEDBACK_GID
                elif type == 'Bug':
                    type_value = BUG_GID

                task_data = {
                    "data": {
                        "name": task_name,
                        "notes": notes,
                        "projects": [PROJECT_ID],
                        "workspace": WORKSPACE_ID,
                        "assignee": "me",
                        "due_on": date_created.strftime('%Y-%m-%d'),
                        "custom_fields": {
                            "1209986713225003": type_value,
                            "1209987354808872": {
                                "date": date_created.strftime('%Y-%m-%d')
                            }

                        }
                    }
                }

                # Asana API request to create the task
                opts = {}
                response = requests.post(
                    "https://app.asana.com/api/1.0/tasks",
                    headers={
                        "Authorization": f"Bearer {ASANA_PAT}",
                        "Content-Type": "application/json"
                    },
                    json=task_data
                )

                if response.status_code == 201:
                    task_gid = response.json()['data']['gid']
                    st.success("✅ Ticket Submitted!")


                else:
                    st.error(f"❌ Error creating task: {response.json()['errors']}")

            except Exception as e:
                st.error(f"❌ Error: {e}")

    st.write("\n")
    st.write("\n")