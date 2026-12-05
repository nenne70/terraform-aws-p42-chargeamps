#
# ChargeAmpsDispatcher: EventBridge Scheduler, every var.chargeamps_poll_interval_minutes (default 15).
#
resource "aws_scheduler_schedule_group" "chargeamps" {
  name = "Poll-ChargeAmps"
  tags = merge(
    local.tags,
    {
      Description = "Schedule group for polling Charge Amps"
    },
  )
}

resource "aws_scheduler_schedule" "chargeamps_poll" {
  name = "ChargeAmpsPoll"
  flexible_time_window {
    mode = "OFF"
  }
  group_name          = aws_scheduler_schedule_group.chargeamps.name
  schedule_expression = "rate(${var.chargeamps_poll_interval_minutes} minutes)"
  target {
    arn      = module.chargeamps_dispatcher_lambda.function_arn
    role_arn = aws_iam_role.eventbridge_scheduler_role.arn
  }
}

#
# ChargeAmpsEventHandler — EventBridge rule on the PAL bus. It reacts to four events (see
# ChargeAmp42EventHandler/Readme.md in lambda-cs-p42-chargeamps): PlaceOfUseCreated, which, when the event's
# Attributes have a chargepointId, sets the place of use on that charge point, and PlaceOfUseUpdated, handled the same
# way when no charge point has the place of use yet. LocationCreated and LocationUpdated give the location name. Both the plain detail-type and the one
# with the "Event" suffix of the P42PAL event class are matched, because the handler accepts either; events from this
# piece itself are left out.
resource "aws_cloudwatch_event_rule" "chargeamps_events" {
  name        = "ChargeAmpsEvents"
  description = "PAL bus events that the Charge Amps piece reacts to: PlaceOfUse and Location created and updated"

  event_pattern = jsonencode({
    "detail-type" : [
      "PlaceOfUseCreated",
      "PlaceOfUseCreatedEvent",
      "PlaceOfUseUpdated",
      "PlaceOfUseUpdatedEvent",
      "LocationCreated",
      "LocationCreatedEvent",
      "LocationUpdated",
      "LocationUpdatedEvent",
    ],
    "source" : [{ "anything-but" : "pal.chargeamps" }]
  })

  event_bus_name = var.eventbus

  tags = merge(
    local.tags,
    {
      Description = "Rule to be triggered when a Charge Amps-relevant PAL bus event has occurred."
    },
  )
}

resource "aws_cloudwatch_event_target" "chargeamps_event_handler" {
  arn            = module.chargeamps_event_handler_lambda.function_arn
  rule           = aws_cloudwatch_event_rule.chargeamps_events.name
  event_bus_name = var.eventbus
}

resource "aws_lambda_permission" "allow_eventbridge_rule" {
  statement_id  = "AllowExecutionFromEventBridgeRule"
  action        = "lambda:InvokeFunction"
  function_name = module.chargeamps_event_handler_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.chargeamps_events.arn
}
