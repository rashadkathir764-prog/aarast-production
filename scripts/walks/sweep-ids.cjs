// Prints a demo owner's ids for the route sweep, as key=value pairs: the
// groom's by default, another owner's by the end of their phone
// (node sweep-ids.cjs 777000102 for the bride).
const { PrismaClient } = require('../../backend/node_modules/@prisma/client');
const prisma = new PrismaClient();
const phoneEnd = process.argv[2] || '777000101';

(async () => {
  const user = await prisma.user.findFirstOrThrow({
    where: { phone: { endsWith: phoneEnd } },
  });
  const plan = await prisma.weddingPlan.findFirstOrThrow({
    where: { ownerUserId: user.id },
  });
  const planWhere = { weddingPlanId: plan.id };
  const category = await prisma.budgetCategory.findFirstOrThrow({ where: planWhere });
  const cost = await prisma.weddingCost.findFirstOrThrow({ where: planWhere });
  const schedule = await prisma.paymentSchedule.findFirstOrThrow({
    where: { weddingCost: { weddingPlanId: plan.id } },
  });
  const payment = await prisma.costPayment.findFirstOrThrow({
    where: { weddingCost: { weddingPlanId: plan.id } },
  });
  const task = await prisma.weddingTask.findFirstOrThrow({ where: planWhere });
  const guest = await prisma.guest.findFirstOrThrow({ where: planWhere });
  const member = await prisma.sharedMember.findFirstOrThrow({ where: planWhere });
  const quote = await prisma.quoteRequest.findFirstOrThrow({ where: planWhere });
  const booked = await prisma.booking.findFirstOrThrow({
    where: { quoteRequest: planWhere },
  });
  const ids = {
    planId: plan.id,
    categoryId: category.id,
    costId: cost.id,
    scheduleId: schedule.id,
    paymentId: payment.id,
    taskId: task.id,
    guestId: guest.id,
    memberId: member.id,
    quoteId: quote.id,
    bookedQuoteId: booked.quoteRequestId,
    providerId: quote.providerId,
    conversationId: quote.conversationId,
  };
  console.log(Object.entries(ids).map(([key, value]) => `${key}=${value}`).join(','));
  await prisma.$disconnect();
})().catch((error) => {
  console.error(error.message.slice(0, 300));
  process.exit(1);
});
