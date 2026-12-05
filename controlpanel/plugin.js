/**
 * Charge Amps — Control Panel configuration plugin.
 *
 * S3 path must match getName(): plugins/chargeamps/plugin.js
 *
 * @see terraform-aws-p42_controlpanel/docs/PLUGIN_CONTRACT.md
 */
class PALChargeAmpsPlugin extends ControlPanelPlugin {

    getName()        { return 'chargeamps'; }
    getDisplayName() { return 'Charge Amps'; }
    getDescription() { return 'Charge Amps — EV charger integration: charging sessions, meter readings and status changes via the Charge Amps External API'; }

    // A plain emoji like other plugins use; the Charge Amps logo is not inlined (no licence checked).
    getIcon() { return '🔌'; }

    getLambdaFunctions() {
        return [
            'ChargeAmpsMgmt',
            'ChargeAmpsDispatcher',
            'ChargeAmpsPollWorker',
            'ChargeAmpsHistoryWorker',
            'ChargeAmpsEventHandler',
            'ChargeAmpsApi',
        ];
    }

    getStatusChecks() {
        return [
            { type: 'lambda', label: 'Charge Amps Management',
                functionName:  'ChargeAmpsMgmt',
                windowMinutes: 30,
                maxErrors:     2,
              },
            { type: 'lambda', label: 'Charge Amps Dispatcher',
                functionName:  'ChargeAmpsDispatcher',
                windowMinutes: 30,
                maxErrors:     1,
              },
            { type: 'lambda', label: 'Charge Amps Poll Worker',
                functionName:  'ChargeAmpsPollWorker',
                windowMinutes: 30,
                maxErrors:     5,
              },
            { type: 'lambda', label: 'Charge Amps History Worker',
                functionName:  'ChargeAmpsHistoryWorker',
                windowMinutes: 60,
                maxErrors:     5,
              },
            { type: 'lambda', label: 'Charge Amps Event Handler',
                functionName:  'ChargeAmpsEventHandler',
                windowMinutes: 15,
                maxErrors:     1,
              },
            { type: 'lambda', label: 'Charge Amps API',
                functionName:  'ChargeAmpsApi',
                windowMinutes: 15,
                maxErrors:     1,
              },
        ];
    }

    // SSM parameters provisioned in ssm.tf. The Lambdas read baseUrl/ttlMonths/apiTimeZone at cold
    // start via ChargeAmpsConfigLoader, so edits below take effect without a redeploy (ssm.tf sets
    // lifecycle.ignore_changes on those). readonly: true entries are Terraform-managed.
    getSsmParameters() {
        return [
            {
                name:     '/pal/chargeamps/version',
                formKey:  'pieceVersion',
                label:    'Version',
                type:     'string',
                readonly: true,
            },
            {
                name:     '/pal/chargeamps/github-org',
                formKey:  'githubOrg',
                label:    'GitHub Organisation',
                type:     'string',
                readonly: true,
            },
            {
                name:     '/pal/chargeamps/github-repo',
                formKey:  'githubRepo',
                label:    'GitHub Repository',
                type:     'string',
                readonly: true,
            },
            {
                name:        '/pal/chargeamps/poll-interval-minutes',
                formKey:     'pollIntervalMinutes',
                label:       'Poll Frequency (minutes)',
                description: 'How often every login is polled (5, 10 or 15, default 15). Mirrors var.chargeamps_poll_interval_minutes.',
                type:        'string',
                readonly:    true,
            },
            {
                name:        '/pal/chargeamps/data-lake-enabled',
                formKey:     'dataLakeEnabled',
                label:       'Datalake Enabled',
                description: 'Mirrors var.enable_data_lake from variables.tf.',
                type:        'checkbox',
                readonly:    true,
            },
            {
                name:        '/pal/chargeamps/base-url',
                formKey:     'baseUrl',
                label:       'Charge Amps API Base URL',
                description: 'Seeded from var.chargeamps_base_url (default https://eapi.charge.space/) on first deploy; editable here afterwards without a redeploy.',
                type:        'string',
            },
            {
                name:        '/pal/chargeamps/api-time-zone',
                formKey:     'apiTimeZone',
                label:       'API Time Zone',
                description: 'IANA time zone (e.g. UTC or Europe/Stockholm) of Charge Amps timestamps that have no UTC offset. Verify against the Charge Amps app after the first poll.',
                type:        'string',
            },
            {
                name:        '/pal/chargeamps/default-retention-days',
                formKey:     'defaultRetentionDays',
                label:       'Default Retention (days)',
                description: 'Days a new login keeps its data. Existing logins are changed through PUT /management/locations/{locationid}/settings.',
                type:        'string',
                inputType:   'number',
                inputMin:    1,
            },
            {
                name:        '/pal/chargeamps/synthetic-metrics-interval-minutes',
                formKey:     'syntheticMetricsIntervalMinutes',
                label:       'Synthetic Metrics Interval (minutes)',
                description: 'Spacing of the synthetic meter readings made from sessions (GET /chargepoints/{id}/metrics?sessions=true). Should match the poll interval. Seeded from var.chargeamps_synthetic_metrics_interval_minutes (default 15); editable here afterwards without a redeploy.',
                type:        'string',
                inputType:   'number',
                inputMin:    1,
                inputMax:    60,
            },
            {
                name:        '/pal/chargeamps/synthetic-night-charging-power-kw',
                formKey:     'syntheticNightChargingPowerKw',
                label:       'Synthetic Night Charging Power (kW)',
                description: 'Lowest power a charger is assumed to deliver in a night session (starts after 22:00, ends by 08:00, Stockholm time) in the synthetic readings and status changes made from sessions (sessions=true): max(the session\'s average power, this power) from the start of the session until its energy is delivered, then idle. Other sessions are spread over their whole length. Seeded from var.chargeamps_synthetic_night_charging_power_kw (default 7); editable here afterwards without a redeploy.',
                type:        'string',
                inputType:   'number',
                inputMin:    1,
                inputMax:    25,
            },
        ];
    }

    getConfigForm(config) {
        return `
        <div class="plugin-header">
            <span class="plugin-icon-large">${this.getIcon()}</span>
            <div>
                <h2>${this.getDisplayName()}</h2>
                <p class="plugin-description">${this.getDescription()}</p>
            </div>
        </div>

        <div class="cp-tabs">
            <button class="cp-tab cp-tab-active" data-tab="env">Properties</button>
            <button class="cp-tab" data-tab="config">Configuration</button>
            <button class="cp-tab" data-tab="terraform">Terraformed</button>
        </div>

        <div id="cp-panel-env" class="cp-tab-panel cp-panel-active">
            <p class="hint" style="margin-bottom:1rem">
                Lambda environment properties are read-only in Control Panel.
                Change them through Terraform.
            </p>
            ${this.renderLambdaEnvSections(config)}
        </div>

        <div id="cp-panel-config" class="cp-tab-panel">
            <form id="${this.getName()}-config-form">
                <p class="hint" style="margin-bottom:1rem">
                    Changes here take effect on the Lambdas' next cold start — no redeploy needed.
                </p>
                <fieldset class="form-section">
                    <legend>Charge Amps External API</legend>
                    ${this.renderSsmField(config, 'baseUrl')}
                    ${this.renderSsmField(config, 'apiTimeZone')}
                    ${this.renderSsmField(config, 'defaultRetentionDays')}
                </fieldset>
                <div class="form-actions">
                    <button type="submit" class="btn btn-primary">Save</button>
                </div>
            </form>
        </div>

        <div id="cp-panel-terraform" class="cp-tab-panel">
            <p class="hint" style="margin-bottom:1rem">
                These values are set by Terraform and cannot be changed here.
                They are updated automatically when the piece is redeployed.
                Logins are added, configured and removed through the management API. Their secrets are never shown here.
            </p>
            <fieldset class="form-section">
                <legend>Piece Identity</legend>
                ${this.renderSsmField(config, 'pieceVersion')}
                ${this.renderSsmField(config, 'githubOrg')}
                ${this.renderSsmField(config, 'githubRepo')}
            </fieldset>
            <fieldset class="form-section">
                <legend>Deployment</legend>
                ${this.renderSsmField(config, 'pollIntervalMinutes')}
                ${this.renderSsmField(config, 'dataLakeEnabled')}
            </fieldset>
        </div>`;
    }

    afterRender(config) {
        document.querySelectorAll('.cp-tab').forEach(tab => {
            tab.addEventListener('click', () => {
                document.querySelectorAll('.cp-tab').forEach(t => t.classList.remove('cp-tab-active'));
                document.querySelectorAll('.cp-tab-panel').forEach(p => p.classList.remove('cp-panel-active'));
                tab.classList.add('cp-tab-active');
                document.getElementById(`cp-panel-${tab.dataset.tab}`).classList.add('cp-panel-active');
            });
        });
    }
}

controlPanelRegistry.register(new PALChargeAmpsPlugin());
