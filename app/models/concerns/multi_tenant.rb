require 'httpx'

module MultiTenant
    extend ActiveSupport::Concern

    included do
        # Sets the branch to base content on. This is optional.
        class_attribute :base_branch_id

        # Sets the database name. This is required.
        def self.database_name=(database_name)
            @@database_name = database_name
        end

        # Gets the database name or errors if it doesn't exist.
        def self.database_name
            raise Exception.new('self.database_name is required to be set') if @@database_name.nil?
            @@database_name
        end

        # Create the database before the user that might need it.
        before_create :create_database

        # Since this record is the owner of the database, we want to destroy this
        # before the record is destroyed. This means we will know it is gone before
        # returning a potentially misleading success.
        before_destroy :destroy_database

        # Use this database for all ActiveRecord actions within the block.
        def database(&block)
            # Get the original configration.
            original_config = ActiveRecord::Base.connection_db_config

            # Establish a new connection.
            branch_id = self.database_information['branch_id']
            db_url = self.database_information['database_url']
            config = ActiveRecord::DatabaseConfigurations::UrlConfig::new(
                Rails.env, branch_id, db_url, { adapter: 'postgresql' },
            )
            ActiveRecord::Base.establish_connection(config)

            # Call the block.
            block.call if block_given?
        ensure
            # Revert back to the previous configuration.
            ActiveRecord::Base.establish_connection(original_config)
        end

        private

        # Get mandatory variables. You can replace this if you want to use Rails secrets.
        def self.get_mandatory_variable(var)
            e = ENV[var]
            raise Exception.new("#{var} is required to be set") if e.nil? || e.empty?
            e
        end

        # Creates the database in the Neon API.
        def create_database
            # Get everything needed to build the request.
            api_token = self.class.get_mandatory_variable('NEON_API_TOKEN')
            project_id = self.class.get_mandatory_variable('NEON_PROJECT_ID')
            body = {
                'project' => {
                    'name' => "TENANT_COMMON_NAME#{Time.now.strftime('%Y%m%d%H%M%S')}",
                    'default_endpoint_settings' => {
                        'autoscaling_limit_min_cu' => 1,
                        'autoscaling_limit_max_cu' => 1,
                    },
                },
            }
            body['project']['org_id'] = 'org-...-...-...'

            # Start by branching off from the base branch.
            project_id_enc = CGI.escape(project_id)
            url = "https://console.neon.tech/api/v2/projects"
            resp = HTTPX.post(
                url, headers: { 'Authorization' => "Bearer #{api_token}" },
                json: body,
            )
            resp.raise_for_status

            # Get the database information.
            branch_json = resp.json
            endpoint = branch_json['connection_uris'].find { |e| e['connection_parameters']['database'] == 'neondb' }
            self.database_information = {
                'branch_id' => branch_json['branch']['id'],
                'database_url' => endpoint['connection_uri']
            }
        end

        # Destroys the database in the Neon API.
        def destroy_database
            api_token = self.class.get_mandatory_variable('NEON_API_TOKEN')
            project_id = self.class.get_mandatory_variable('NEON_PROJECT_ID')
            project_id_enc = CGI.escape(project_id)
            url = "https://console.neon.tech/api/v2/projects/#{project_id_enc}"
            HTTPX.delete(
                url, headers: { 'Authorization' => "Bearer #{api_token}" },
            ).raise_for_status
        end
    end
end
