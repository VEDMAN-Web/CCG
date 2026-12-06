import Joi from "joi";

const calculateCardGradeValidation = {
  body: Joi.object().keys({
    "L/R": Joi.string()
      .pattern(/^\d+(\.\d+)?,\d+(\.\d+)?$/)
      .required()
      .messages({
        "string.pattern.base": `"L/R" must be in format like "24,50"`,
      }),

    "T/B": Joi.string()
      .pattern(/^\d+(\.\d+)?,\d+(\.\d+)?$/)
      .required()
      .messages({
        "string.pattern.base": `"T/B" must be in format like "49,50"`,
      }),

    AI_Grade: Joi.alternatives()
      .try(
        Joi.number().min(1).max(10),
        Joi.string().pattern(/^(\d{1,2})(\.\d{1,2})?$/)
      )
      .optional()
      .messages({
        "string.pattern.base": `"AI_Grade" must be a number or string like "9.5", "10.00"`,
        "number.base": `"AI_Grade" must be a number`,
      }),
  }),
};


export default {
  calculateCardGradeValidation,
};
